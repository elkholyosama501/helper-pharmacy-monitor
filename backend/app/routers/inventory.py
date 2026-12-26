import json
from datetime import date, datetime, timedelta
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query

from ..auth import get_current_user, require_roles
from ..database import db_session, get_settings, log_audit
from ..schemas import PriceUpdateRequest
from ..services.realtime import hub

router = APIRouter(prefix="/api/inventory", tags=["inventory"])


def _enrich_item(row: dict, today: date) -> dict:
    item = dict(row)
    days_to_expiry = None
    expiry_status = "ok"
    if item.get("expiry_date"):
        try:
            exp = datetime.strptime(item["expiry_date"][:10], "%Y-%m-%d").date()
            days_to_expiry = (exp - today).days
            if days_to_expiry < 0:
                expiry_status = "expired"
            elif days_to_expiry <= 30:
                expiry_status = "critical"
            elif days_to_expiry <= 90:
                expiry_status = "warning"
        except Exception:
            pass
    item["days_to_expiry"] = days_to_expiry
    item["expiry_status"] = expiry_status
    item["is_shortage"] = float(item["stock_qty"]) <= float(item["reorder_level"])
    return item


@router.get("/items")
def list_items(
    filter_type: str = Query(default="all", pattern="^(all|shortages|expiring)$"),
    search: Optional[str] = Query(default=None),
    current_user: dict = Depends(get_current_user),
):
    today = date.today()
    with db_session() as conn:
        settings = get_settings(conn)
        warn_days = int(settings.get("expiry_warning_days", 90))
        expiry_cutoff = (today + timedelta(days=warn_days)).isoformat()

        query = "SELECT * FROM inventory_items WHERE 1=1"
        params = []
        if filter_type == "shortages":
            query += " AND stock_qty <= reorder_level"
        elif filter_type == "expiring":
            query += " AND expiry_date IS NOT NULL AND expiry_date <= ?"
            params.append(expiry_cutoff)

        if search:
            s = f"%{search.strip()}%"
            query += " AND (name_ar LIKE ? OR name_en LIKE ? OR barcode LIKE ? OR helper_item_code LIKE ?)"
            params.extend([s, s, s, s])

        if filter_type == "expiring":
            query += " ORDER BY expiry_date ASC"
        elif filter_type == "shortages":
            query += " ORDER BY stock_qty ASC"
        else:
            query += " ORDER BY name_ar ASC"

        rows = conn.execute(query, params).fetchall()

    return [_enrich_item(dict(r), today) for r in rows]


@router.put("/items/{item_code}/price")
async def update_item_price(
    item_code: str,
    payload: PriceUpdateRequest,
    current_user: dict = Depends(require_roles("owner", "manager")),
):
    with db_session() as conn:
        item = conn.execute(
            "SELECT * FROM inventory_items WHERE helper_item_code = ?", (item_code,)
        ).fetchone()
        if not item:
            raise HTTPException(status_code=404, detail="الصنف غير موجود")

        new_disc = payload.discount_pct if payload.discount_pct is not None else item["discount_pct"]
        conn.execute(
            """
            UPDATE inventory_items
            SET sale_price = ?, discount_pct = ?, updated_at = datetime('now')
            WHERE helper_item_code = ?
            """,
            (payload.sale_price, new_disc, item_code),
        )
        cmd_payload = {
            "name_ar": item["name_ar"],
            "old_price": item["sale_price"],
            "sale_price": payload.sale_price,
            "old_discount_pct": item["discount_pct"],
            "discount_pct": new_disc,
            "note": payload.note,
        }
        cur = conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES ('update_price', ?, ?, 'pending', ?, 'تم جدولة أمر تعديل السعر لوكيل Helper')
            """,
            (item_code, json.dumps(cmd_payload, ensure_ascii=False), current_user["full_name"]),
        )
        cmd_id = cur.lastrowid
        log_audit(
            conn,
            current_user["full_name"],
            "تعديل سعر/خصم صنف",
            f"{item['name_ar']} ({item_code})",
            f"السعر: {item['sale_price']} → {payload.sale_price} ج.م | الخصم: {new_disc}%",
        )
        updated = _enrich_item(
            dict(conn.execute("SELECT * FROM inventory_items WHERE helper_item_code = ?", (item_code,)).fetchone()),
            date.today(),
        )

    await hub.broadcast("inventory_updated", updated)
    return {"item": updated, "command_id": cmd_id}
