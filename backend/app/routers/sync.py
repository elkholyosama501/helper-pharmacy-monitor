import json
from typing import List

from fastapi import APIRouter, Depends, HTTPException

from ..auth import verify_agent_key
from ..database import db_session, log_audit
from ..schemas import AgentHeartbeat, CommandResultRequest, SyncPushPayload
from ..services.alerts import (
    create_alert_if_new,
    evaluate_inventory_alerts,
    evaluate_invoice_alerts,
    evaluate_shift_alerts,
)
from ..services.realtime import hub

router = APIRouter(prefix="/api/sync", tags=["sync"])


@router.post("/heartbeat")
async def agent_heartbeat(payload: AgentHeartbeat, _: str = Depends(verify_agent_key)):
    with db_session() as conn:
        conn.execute(
            """
            UPDATE agent_status
            SET agent_name = ?,
                mode = ?,
                helper_data_path = ?,
                vfpoledb_available = ?,
                write_enabled = ?,
                tables_synced = ?,
                last_sync_summary = ?,
                version = ?,
                last_heartbeat = datetime('now')
            WHERE id = 1
            """,
            (
                payload.agent_name,
                payload.mode,
                payload.helper_data_path,
                int(payload.vfpoledb_available),
                int(payload.write_enabled),
                payload.tables_synced,
                payload.summary or "الوكيل متصل ويعمل بشكل طبيعي",
                payload.version,
            ),
        )
        status_row = dict(conn.execute("SELECT * FROM agent_status WHERE id = 1").fetchone())

    await hub.broadcast("agent_heartbeat", status_row)
    return {"ok": True, "status": status_row}


@router.post("/push")
async def push_snapshot(payload: SyncPushPayload, _: str = Depends(verify_agent_key)):
    new_alerts: List[dict] = []
    counts = {
        "invoices": 0,
        "shifts": 0,
        "inventory_items": 0,
        "suppliers": 0,
        "purchase_invoices": 0,
        "customers": 0,
        "employees": 0,
    }

    with db_session() as conn:
        for inv in payload.invoices:
            conn.execute(
                """
                INSERT INTO invoices
                    (helper_inv_no, invoice_type, payment_method, cashier_name, customer_name,
                     shift_code, items_count, subtotal, discount_amount, discount_pct,
                     net_total, estimated_profit, approval_status, notes, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
                ON CONFLICT(helper_inv_no) DO UPDATE SET
                    invoice_type = excluded.invoice_type,
                    net_total = excluded.net_total,
                    discount_amount = excluded.discount_amount,
                    discount_pct = excluded.discount_pct,
                    updated_at = datetime('now')
                """,
                (
                    inv["helper_inv_no"],
                    inv.get("invoice_type", "sale"),
                    inv.get("payment_method", "cash"),
                    inv.get("cashier_name", "كاشير"),
                    inv.get("customer_name", "عميل نقدي"),
                    inv.get("shift_code", ""),
                    int(inv.get("items_count", 1)),
                    float(inv.get("subtotal", inv.get("net_total", 0))),
                    float(inv.get("discount_amount", 0)),
                    float(inv.get("discount_pct", 0)),
                    float(inv.get("net_total", 0)),
                    float(inv.get("estimated_profit", 0)),
                    inv.get("approval_status", "auto_approved"),
                    inv.get("notes", ""),
                    inv.get("created_at", "2026-12-25 12:00:00"),
                ),
            )
            counts["invoices"] += 1
            new_alerts.extend(evaluate_invoice_alerts(conn, inv))

        for sh in payload.shifts:
            conn.execute(
                """
                INSERT INTO shifts
                    (helper_shift_code, cashier_name, cashier_code, opened_at, closed_at, status,
                     opening_cash, expected_cash, actual_cash, variance, cash_sales, card_sales,
                     credit_sales, returns_total, invoices_count, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
                ON CONFLICT(helper_shift_code) DO UPDATE SET
                    closed_at = excluded.closed_at,
                    status = excluded.status,
                    expected_cash = excluded.expected_cash,
                    actual_cash = excluded.actual_cash,
                    variance = excluded.variance,
                    cash_sales = excluded.cash_sales,
                    card_sales = excluded.card_sales,
                    credit_sales = excluded.credit_sales,
                    returns_total = excluded.returns_total,
                    invoices_count = excluded.invoices_count,
                    updated_at = datetime('now')
                """,
                (
                    sh["helper_shift_code"],
                    sh.get("cashier_name", "كاشير"),
                    sh.get("cashier_code", ""),
                    sh.get("opened_at", "2026-12-25 08:00:00"),
                    sh.get("closed_at"),
                    sh.get("status", "open"),
                    float(sh.get("opening_cash", 0)),
                    float(sh.get("expected_cash", 0)),
                    sh.get("actual_cash"),
                    sh.get("variance"),
                    float(sh.get("cash_sales", 0)),
                    float(sh.get("card_sales", 0)),
                    float(sh.get("credit_sales", 0)),
                    float(sh.get("returns_total", 0)),
                    int(sh.get("invoices_count", 0)),
                ),
            )
            counts["shifts"] += 1
            new_alerts.extend(evaluate_shift_alerts(conn, sh))

        for item in payload.inventory_items:
            conn.execute(
                """
                INSERT INTO inventory_items
                    (helper_item_code, barcode, name_ar, name_en, category, manufacturer, unit,
                     cost_price, sale_price, discount_pct, stock_qty, reorder_level, batch_no, expiry_date, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
                ON CONFLICT(helper_item_code) DO UPDATE SET
                    name_ar = excluded.name_ar,
                    cost_price = excluded.cost_price,
                    sale_price = excluded.sale_price,
                    discount_pct = excluded.discount_pct,
                    stock_qty = excluded.stock_qty,
                    reorder_level = excluded.reorder_level,
                    batch_no = excluded.batch_no,
                    expiry_date = excluded.expiry_date,
                    updated_at = datetime('now')
                """,
                (
                    item["helper_item_code"],
                    item.get("barcode", ""),
                    item.get("name_ar", item["helper_item_code"]),
                    item.get("name_en", ""),
                    item.get("category", "أدوية"),
                    item.get("manufacturer", ""),
                    item.get("unit", "علبة"),
                    float(item.get("cost_price", 0)),
                    float(item.get("sale_price", 0)),
                    float(item.get("discount_pct", 0)),
                    float(item.get("stock_qty", 0)),
                    float(item.get("reorder_level", 10)),
                    item.get("batch_no", ""),
                    item.get("expiry_date"),
                ),
            )
            counts["inventory_items"] += 1
            new_alerts.extend(evaluate_inventory_alerts(conn, item))

        for sup in payload.suppliers:
            conn.execute(
                """
                INSERT INTO suppliers
                    (helper_sup_code, name, phone, balance_due, total_purchases_month, last_invoice_date, payment_terms, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, datetime('now'))
                ON CONFLICT(helper_sup_code) DO UPDATE SET
                    name = excluded.name,
                    balance_due = excluded.balance_due,
                    total_purchases_month = excluded.total_purchases_month,
                    last_invoice_date = excluded.last_invoice_date,
                    updated_at = datetime('now')
                """,
                (
                    sup["helper_sup_code"],
                    sup.get("name", ""),
                    sup.get("phone", ""),
                    float(sup.get("balance_due", 0)),
                    float(sup.get("total_purchases_month", 0)),
                    sup.get("last_invoice_date"),
                    sup.get("payment_terms", "30 يوم"),
                ),
            )
            counts["suppliers"] += 1

        for pur in payload.purchase_invoices:
            conn.execute(
                """
                INSERT INTO purchase_invoices
                    (helper_pur_no, supplier_name, supplier_code, invoice_date, items_count, total_amount, paid_amount, status, due_date, notes)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(helper_pur_no) DO UPDATE SET
                    total_amount = excluded.total_amount,
                    paid_amount = excluded.paid_amount,
                    status = excluded.status
                """,
                (
                    pur["helper_pur_no"],
                    pur.get("supplier_name", ""),
                    pur.get("supplier_code", ""),
                    pur.get("invoice_date", "2026-12-25"),
                    int(pur.get("items_count", 0)),
                    float(pur.get("total_amount", 0)),
                    float(pur.get("paid_amount", 0)),
                    pur.get("status", "posted"),
                    pur.get("due_date"),
                    pur.get("notes", ""),
                ),
            )
            counts["purchase_invoices"] += 1

        for cust in payload.customers:
            conn.execute(
                """
                INSERT INTO customers
                    (helper_cust_code, name, phone, credit_balance, credit_limit, last_payment_date, last_purchase_date, is_overdue, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
                ON CONFLICT(helper_cust_code) DO UPDATE SET
                    name = excluded.name,
                    credit_balance = excluded.credit_balance,
                    credit_limit = excluded.credit_limit,
                    is_overdue = excluded.is_overdue,
                    updated_at = datetime('now')
                """,
                (
                    cust["helper_cust_code"],
                    cust.get("name", ""),
                    cust.get("phone", ""),
                    float(cust.get("credit_balance", 0)),
                    float(cust.get("credit_limit", 2000)),
                    cust.get("last_payment_date"),
                    cust.get("last_purchase_date"),
                    int(bool(cust.get("is_overdue", False))),
                ),
            )
            counts["customers"] += 1

        for emp in payload.employees:
            conn.execute(
                """
                INSERT INTO employees
                    (helper_emp_code, name, role_title, phone, is_active, can_apply_discount, max_discount_pct, can_void_invoice, can_process_return, can_edit_price, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
                ON CONFLICT(helper_emp_code) DO UPDATE SET
                    name = excluded.name,
                    role_title = excluded.role_title,
                    updated_at = datetime('now')
                """,
                (
                    emp["helper_emp_code"],
                    emp.get("name", ""),
                    emp.get("role_title", "موظف"),
                    emp.get("phone", ""),
                    int(bool(emp.get("is_active", True))),
                    int(bool(emp.get("can_apply_discount", True))),
                    float(emp.get("max_discount_pct", 10.0)),
                    int(bool(emp.get("can_void_invoice", False))),
                    int(bool(emp.get("can_process_return", False))),
                    int(bool(emp.get("can_edit_price", False))),
                ),
            )
            counts["employees"] += 1

        summary_text = payload.summary or (
            f"مزامنة {counts['invoices']} فاتورة، {counts['inventory_items']} صنف، {counts['shifts']} وردية"
        )
        conn.execute(
            """
            UPDATE agent_status
            SET last_heartbeat = datetime('now'),
                last_sync_at = datetime('now'),
                last_sync_summary = ?,
                tables_synced = ?
            WHERE id = 1
            """,
            (summary_text, sum(1 for v in counts.values() if v > 0)),
        )

    await hub.broadcast("sync_completed", {"counts": counts, "new_alerts_count": len(new_alerts)})
    for alert in new_alerts:
        await hub.broadcast("alert_created", alert)

    return {"ok": True, "counts": counts, "new_alerts_count": len(new_alerts)}


@router.get("/commands/pending")
def pull_pending_commands(_: str = Depends(verify_agent_key)):
    with db_session() as conn:
        rows = conn.execute(
            "SELECT * FROM commands WHERE status = 'pending' ORDER BY id ASC LIMIT 25"
        ).fetchall()
        commands = []
        for r in rows:
            item = dict(r)
            try:
                item["payload"] = json.loads(item["payload_json"])
            except Exception:
                item["payload"] = {}
            conn.execute("UPDATE commands SET status = 'sent' WHERE id = ?", (r["id"],))
            item["status"] = "sent"
            commands.append(item)
    return {"commands": commands}


@router.post("/commands/{cmd_id}/result")
async def report_command_result(
    cmd_id: int,
    payload: CommandResultRequest,
    _: str = Depends(verify_agent_key),
):
    alert_obj = None
    with db_session() as conn:
        cmd = conn.execute("SELECT * FROM commands WHERE id = ?", (cmd_id,)).fetchone()
        if not cmd:
            raise HTTPException(status_code=404, detail="الأمر غير موجود")

        executed_sql = "datetime('now')" if payload.status in ("executed", "failed") else "executed_at"
        conn.execute(
            f"""
            UPDATE commands
            SET status = ?, agent_message = ?, executed_at = {executed_sql}
            WHERE id = ?
            """,
            (payload.status, payload.message, cmd_id),
        )
        log_audit(
            conn,
            "Helper Agent",
            f"نتيجة أمر ({payload.status})",
            f"CMD-{cmd_id} ({cmd['command_type']})",
            payload.message,
        )
        if payload.status == "failed":
            alert_obj = create_alert_if_new(
                conn,
                alert_type="command_failed",
                severity="critical",
                title=f"فشل تنفيذ أمر على Helper (#{cmd_id})",
                message=payload.message or f"تعذر تنفيذ الأمر {cmd['command_type']} على الهدف {cmd['target_code']}.",
                entity_type="command",
                entity_id=str(cmd_id),
            )
        updated = dict(conn.execute("SELECT * FROM commands WHERE id = ?", (cmd_id,)).fetchone())

    await hub.broadcast("command_updated", updated)
    if alert_obj:
        await hub.broadcast("alert_created", alert_obj)
    return {"ok": True, "command": updated}
