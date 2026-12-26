import sqlite3
from datetime import date, datetime
from typing import List, Optional

from ..database import get_settings


def create_alert_if_new(
    conn: sqlite3.Connection,
    alert_type: str,
    severity: str,
    title: str,
    message: str,
    entity_type: str = "",
    entity_id: str = "",
    dedup_key: Optional[str] = None,
) -> Optional[dict]:
    if dedup_key:
        exists = conn.execute(
            "SELECT id FROM alerts WHERE dedup_key = ?", (dedup_key,)
        ).fetchone()
        if exists:
            return None

    cursor = conn.execute(
        """
        INSERT INTO alerts (alert_type, severity, title, message, entity_type, entity_id, dedup_key)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        """,
        (alert_type, severity, title, message, entity_type, entity_id, dedup_key),
    )
    row = conn.execute("SELECT * FROM alerts WHERE id = ?", (cursor.lastrowid,)).fetchone()
    return dict(row) if row else None


def evaluate_invoice_alerts(conn: sqlite3.Connection, inv: dict) -> List[dict]:
    settings = get_settings(conn)
    created: List[dict] = []
    inv_no = inv["helper_inv_no"]

    if settings.get("notify_voided_invoice", True) and inv.get("invoice_type") == "void":
        a = create_alert_if_new(
            conn,
            alert_type="void_invoice",
            severity="critical",
            title=f"فاتورة ملغاة #{inv_no}",
            message=f"تم إلغاء فاتورة بقيمة {inv['net_total']:.2f} ج.م بواسطة {inv['cashier_name']}.",
            entity_type="invoice",
            entity_id=inv_no,
            dedup_key=f"void:{inv_no}",
        )
        if a:
            created.append(a)

    if settings.get("notify_high_discount", True):
        limit = float(settings.get("max_discount_pct", 15.0))
        if float(inv.get("discount_pct", 0)) > limit:
            a = create_alert_if_new(
                conn,
                alert_type="high_discount",
                severity="warning",
                title=f"خصم مرتفع ({inv['discount_pct']:.1f}%)",
                message=(
                    f"فاتورة #{inv_no} تحتوي على خصم {inv['discount_pct']:.1f}% "
                    f"(الحد الأقصى {limit:.0f}%) بواسطة {inv['cashier_name']}."
                ),
                entity_type="invoice",
                entity_id=inv_no,
                dedup_key=f"disc:{inv_no}",
            )
            if a:
                created.append(a)

    if inv.get("invoice_type") == "return" and inv.get("approval_status") == "pending":
        a = create_alert_if_new(
            conn,
            alert_type="return_pending",
            severity="warning",
            title=f"مرتجع ينتظر الاعتماد #{inv_no}",
            message=f"طلب مرتجع بقيمة {inv['net_total']:.2f} ج.م من {inv['cashier_name']} بانتظار موافقتك.",
            entity_type="invoice",
            entity_id=inv_no,
            dedup_key=f"ret:{inv_no}",
        )
        if a:
            created.append(a)

    return created


def evaluate_shift_alerts(conn: sqlite3.Connection, shift: dict) -> List[dict]:
    settings = get_settings(conn)
    created: List[dict] = []
    if not settings.get("notify_drawer_variance", True):
        return created

    variance = shift.get("variance")
    limit = float(settings.get("drawer_variance_limit", 50.0))
    if variance is not None and abs(float(variance)) >= limit:
        kind = "عجز" if float(variance) < 0 else "زيادة"
        severity = "critical" if float(variance) < 0 else "warning"
        a = create_alert_if_new(
            conn,
            alert_type="drawer_variance",
            severity=severity,
            title=f"{kind} في الدرج ({abs(float(variance)):.2f} ج.م)",
            message=f"وردية {shift['cashier_name']} ({shift['helper_shift_code']}) بها {kind} نقدي قدره {abs(float(variance)):.2f} ج.م.",
            entity_type="shift",
            entity_id=shift["helper_shift_code"],
            dedup_key=f"var:{shift['helper_shift_code']}",
        )
        if a:
            created.append(a)
    return created


def evaluate_inventory_alerts(conn: sqlite3.Connection, item: dict) -> List[dict]:
    settings = get_settings(conn)
    created: List[dict] = []
    code = item["helper_item_code"]
    today_str = date.today().isoformat()

    if settings.get("notify_low_stock", True):
        qty = float(item.get("stock_qty", 0))
        reorder = float(item.get("reorder_level", settings.get("low_stock_threshold", 10)))
        if qty <= reorder:
            severity = "critical" if qty <= 0 else "warning"
            label = "نفد تماماً" if qty <= 0 else f"المتبقي {qty:g} {item.get('unit', 'علبة')}"
            a = create_alert_if_new(
                conn,
                alert_type="low_stock",
                severity=severity,
                title=f"نقص مخزون: {item['name_ar']}",
                message=f"الصنف {item['name_ar']} ({label}) — حد الطلب: {reorder:g}.",
                entity_type="item",
                entity_id=code,
                dedup_key=f"low:{code}:{today_str}",
            )
            if a:
                created.append(a)

    if settings.get("notify_expiry", True) and item.get("expiry_date"):
        try:
            exp = datetime.strptime(item["expiry_date"][:10], "%Y-%m-%d").date()
            days_left = (exp - date.today()).days
            warn_days = int(settings.get("expiry_warning_days", 90))
            if days_left <= warn_days:
                if days_left <= 0:
                    title = f"صنف منتهي الصلاحية: {item['name_ar']}"
                    msg = f"تشغيلة {item.get('batch_no', '-')} انتهت في {exp.isoformat()} (كمية: {item.get('stock_qty', 0):g})."
                    severity = "critical"
                else:
                    title = f"قرب انتهاء صلاحية ({days_left} يوم)"
                    msg = f"{item['name_ar']} — تشغيلة {item.get('batch_no', '-')} تنتهي في {exp.isoformat()}."
                    severity = "critical" if days_left <= 30 else "warning"
                a = create_alert_if_new(
                    conn,
                    alert_type="expiry",
                    severity=severity,
                    title=title,
                    message=msg,
                    entity_type="item",
                    entity_id=code,
                    dedup_key=f"exp:{code}:{item.get('batch_no', '')}:{exp.isoformat()}",
                )
                if a:
                    created.append(a)
        except Exception:
            pass

    return created
