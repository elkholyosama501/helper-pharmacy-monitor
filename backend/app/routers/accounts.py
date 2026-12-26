import json

from fastapi import APIRouter, Depends, HTTPException

from ..auth import get_current_user, require_roles
from ..database import db_session, log_audit
from ..schemas import CustomerPaymentRequest
from ..services.realtime import hub

router = APIRouter(prefix="/api/accounts", tags=["accounts"])


@router.get("/suppliers")
def list_suppliers(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM suppliers ORDER BY balance_due DESC").fetchall()
    return [dict(r) for r in rows]


@router.get("/purchases")
def list_purchases(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM purchase_invoices ORDER BY invoice_date DESC").fetchall()
    return [dict(r) for r in rows]


@router.get("/customers")
def list_customers(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM customers ORDER BY is_overdue DESC, credit_balance DESC").fetchall()
    return [dict(r) for r in rows]


@router.post("/customers/{cust_code}/payment")
async def record_customer_payment(
    cust_code: str,
    payload: CustomerPaymentRequest,
    current_user: dict = Depends(require_roles("owner", "manager")),
):
    with db_session() as conn:
        cust = conn.execute(
            "SELECT * FROM customers WHERE helper_cust_code = ?", (cust_code,)
        ).fetchone()
        if not cust:
            raise HTTPException(status_code=404, detail="العميل غير موجود")

        new_balance = max(0.0, float(cust["credit_balance"]) - payload.amount)
        is_overdue = 1 if new_balance > float(cust["credit_limit"]) else 0
        conn.execute(
            """
            INSERT INTO customer_payments (customer_id, amount, payment_method, recorded_by, notes)
            VALUES (?, ?, ?, ?, ?)
            """,
            (cust["id"], payload.amount, payload.payment_method, current_user["full_name"], payload.notes),
        )
        conn.execute(
            """
            UPDATE customers
            SET credit_balance = ?, is_overdue = ?, last_payment_date = date('now'), updated_at = datetime('now')
            WHERE id = ?
            """,
            (new_balance, is_overdue, cust["id"]),
        )
        cur = conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES ('record_customer_payment', ?, ?, 'pending', ?, 'في انتظار ترحيل السداد إلى Helper')
            """,
            (
                cust_code,
                json.dumps(
                    {
                        "customer_name": cust["name"],
                        "amount": payload.amount,
                        "payment_method": payload.payment_method,
                        "notes": payload.notes,
                    },
                    ensure_ascii=False,
                ),
                current_user["full_name"],
            ),
        )
        cmd_id = cur.lastrowid
        log_audit(
            conn,
            current_user["full_name"],
            "تسجيل سداد عميل آجل",
            f"{cust['name']} ({cust_code})",
            f"مبلغ {payload.amount:.2f} ج.م ({payload.payment_method}) | الرصيد المتبقي: {new_balance:.2f} ج.م",
        )
        updated = dict(conn.execute("SELECT * FROM customers WHERE id = ?", (cust["id"],)).fetchone())

    await hub.broadcast("customer_updated", updated)
    return {"customer": updated, "command_id": cmd_id}
