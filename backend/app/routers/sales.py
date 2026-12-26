import json
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query

from ..auth import get_current_user, require_roles
from ..database import db_session, log_audit
from ..schemas import InvoiceDecisionRequest
from ..services.realtime import hub

router = APIRouter(prefix="/api/sales", tags=["sales"])


@router.get("/invoices")
def list_invoices(
    invoice_type: Optional[str] = Query(default=None),
    approval_status: Optional[str] = Query(default=None),
    search: Optional[str] = Query(default=None),
    current_user: dict = Depends(get_current_user),
):
    query = "SELECT * FROM invoices WHERE 1=1"
    params = []
    if invoice_type and invoice_type != "all":
        query += " AND invoice_type = ?"
        params.append(invoice_type)
    if approval_status and approval_status != "all":
        query += " AND approval_status = ?"
        params.append(approval_status)
    if search:
        s = f"%{search.strip()}%"
        query += " AND (helper_inv_no LIKE ? OR cashier_name LIKE ? OR customer_name LIKE ?)"
        params.extend([s, s, s])
    query += " ORDER BY created_at DESC LIMIT 200"

    with db_session() as conn:
        rows = conn.execute(query, params).fetchall()
    return [dict(r) for r in rows]


@router.get("/invoices/{inv_no}")
def get_invoice_detail(inv_no: str, current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        inv = conn.execute(
            "SELECT * FROM invoices WHERE helper_inv_no = ?", (inv_no,)
        ).fetchone()
        if not inv:
            raise HTTPException(status_code=404, detail="الفاتورة غير موجودة")
        items = conn.execute(
            "SELECT * FROM invoice_items WHERE invoice_id = ?", (inv["id"],)
        ).fetchall()
    result = dict(inv)
    result["items"] = [dict(i) for i in items]
    return result


@router.post("/invoices/{inv_no}/approve")
async def approve_invoice(
    inv_no: str,
    payload: InvoiceDecisionRequest,
    current_user: dict = Depends(require_roles("owner", "manager")),
):
    with db_session() as conn:
        inv = conn.execute(
            "SELECT * FROM invoices WHERE helper_inv_no = ?", (inv_no,)
        ).fetchone()
        if not inv:
            raise HTTPException(status_code=404, detail="الفاتورة غير موجودة")

        conn.execute(
            "UPDATE invoices SET approval_status = 'approved', notes = ?, updated_at = datetime('now') WHERE helper_inv_no = ?",
            (payload.note or inv["notes"], inv_no),
        )
        cur = conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES ('approve_invoice', ?, ?, 'pending', ?, 'في انتظار التنفيذ في برنامج Helper')
            """,
            (
                inv_no,
                json.dumps({"inv_no": inv_no, "decision": "approve", "note": payload.note}, ensure_ascii=False),
                current_user["full_name"],
            ),
        )
        cmd_id = cur.lastrowid
        log_audit(conn, current_user["full_name"], "اعتماد فاتورة/مرتجع", inv_no, payload.note or "تمت الموافقة من التطبيق")
        updated = dict(conn.execute("SELECT * FROM invoices WHERE helper_inv_no = ?", (inv_no,)).fetchone())

    await hub.broadcast("invoice_updated", updated)
    return {"invoice": updated, "command_id": cmd_id}


@router.post("/invoices/{inv_no}/reject")
async def reject_invoice(
    inv_no: str,
    payload: InvoiceDecisionRequest,
    current_user: dict = Depends(require_roles("owner", "manager")),
):
    with db_session() as conn:
        inv = conn.execute(
            "SELECT * FROM invoices WHERE helper_inv_no = ?", (inv_no,)
        ).fetchone()
        if not inv:
            raise HTTPException(status_code=404, detail="الفاتورة غير موجودة")

        conn.execute(
            "UPDATE invoices SET approval_status = 'rejected', notes = ?, updated_at = datetime('now') WHERE helper_inv_no = ?",
            (payload.note or "تم الرفض من التطبيق", inv_no),
        )
        cur = conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES ('reject_invoice', ?, ?, 'pending', ?, 'في انتظار التنفيذ في برنامج Helper')
            """,
            (
                inv_no,
                json.dumps({"inv_no": inv_no, "decision": "reject", "note": payload.note}, ensure_ascii=False),
                current_user["full_name"],
            ),
        )
        cmd_id = cur.lastrowid
        log_audit(conn, current_user["full_name"], "رفض فاتورة/مرتجع", inv_no, payload.note or "تم الرفض من التطبيق")
        updated = dict(conn.execute("SELECT * FROM invoices WHERE helper_inv_no = ?", (inv_no,)).fetchone())

    await hub.broadcast("invoice_updated", updated)
    return {"invoice": updated, "command_id": cmd_id}


@router.get("/shifts")
def list_shifts(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM shifts ORDER BY opened_at DESC").fetchall()
    return [dict(r) for r in rows]
