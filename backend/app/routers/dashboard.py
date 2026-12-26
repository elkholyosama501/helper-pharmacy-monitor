from datetime import date, timedelta

from fastapi import APIRouter, Depends

from ..auth import get_current_user
from ..database import db_session, get_settings

router = APIRouter(prefix="/api/dashboard", tags=["dashboard"])


@router.get("/summary")
def get_summary(current_user: dict = Depends(get_current_user)):
    today = date.today()
    today_prefix = today.isoformat()

    with db_session() as conn:
        settings = get_settings(conn)
        warn_days = int(settings.get("expiry_warning_days", 90))
        expiry_cutoff = (today + timedelta(days=warn_days)).isoformat()

        sales_row = conn.execute(
            """
            SELECT
                COALESCE(SUM(CASE WHEN invoice_type = 'sale' THEN net_total ELSE 0 END), 0) AS total_sales,
                COALESCE(SUM(CASE WHEN invoice_type = 'return' THEN net_total ELSE 0 END), 0) AS total_returns,
                COALESCE(SUM(CASE WHEN invoice_type = 'sale' THEN estimated_profit ELSE 0 END), 0) AS gross_profit,
                COALESCE(SUM(CASE WHEN invoice_type = 'return' THEN estimated_profit ELSE 0 END), 0) AS return_profit,
                COALESCE(SUM(CASE WHEN invoice_type = 'sale' THEN 1 ELSE 0 END), 0) AS sale_count,
                COALESCE(SUM(CASE WHEN invoice_type = 'void' THEN 1 ELSE 0 END), 0) AS void_count,
                COALESCE(SUM(CASE WHEN approval_status = 'pending' THEN 1 ELSE 0 END), 0) AS pending_approvals
            FROM invoices
            """
        ).fetchone()

        shift_row = conn.execute(
            """
            SELECT
                COALESCE(SUM(expected_cash), 0) AS total_expected_cash,
                COALESCE(SUM(CASE WHEN status = 'open' THEN expected_cash ELSE 0 END), 0) AS open_drawer_cash,
                COALESCE(SUM(CASE WHEN variance IS NOT NULL THEN variance ELSE 0 END), 0) AS total_variance,
                COALESCE(SUM(CASE WHEN status = 'open' THEN 1 ELSE 0 END), 0) AS open_shifts_count
            FROM shifts
            """
        ).fetchone()

        inv_row = conn.execute(
            """
            SELECT
                COUNT(*) AS total_items,
                COALESCE(SUM(CASE WHEN stock_qty <= reorder_level THEN 1 ELSE 0 END), 0) AS low_stock_count,
                COALESCE(SUM(CASE WHEN stock_qty <= 0 THEN 1 ELSE 0 END), 0) AS out_of_stock_count,
                COALESCE(SUM(CASE WHEN expiry_date IS NOT NULL AND expiry_date <= ? THEN 1 ELSE 0 END), 0) AS expiring_count,
                COALESCE(SUM(CASE WHEN expiry_date IS NOT NULL AND expiry_date < ? THEN 1 ELSE 0 END), 0) AS expired_count
            FROM inventory_items
            """,
            (expiry_cutoff, today_prefix),
        ).fetchone()

        alerts_row = conn.execute(
            """
            SELECT
                COALESCE(SUM(CASE WHEN is_read = 0 THEN 1 ELSE 0 END), 0) AS unread_alerts,
                COALESCE(SUM(CASE WHEN is_read = 0 AND severity = 'critical' THEN 1 ELSE 0 END), 0) AS critical_alerts
            FROM alerts
            """
        ).fetchone()

        accounts_row = conn.execute(
            """
            SELECT
                (SELECT COALESCE(SUM(balance_due), 0) FROM suppliers) AS suppliers_due,
                (SELECT COALESCE(SUM(credit_balance), 0) FROM customers) AS customers_credit
            """
        ).fetchone()

        cmd_row = conn.execute(
            "SELECT COUNT(*) AS pending_commands FROM commands WHERE status IN ('pending', 'sent', 'executing')"
        ).fetchone()

        agent_row = conn.execute("SELECT * FROM agent_status WHERE id = 1").fetchone()

        # Hourly sales curve (derived cleanly from open/closed shifts + invoices)
        hourly_rows = conn.execute(
            """
            SELECT strftime('%H', created_at) AS hour,
                   COALESCE(SUM(CASE WHEN invoice_type = 'sale' THEN net_total ELSE 0 END), 0) AS total
            FROM invoices
            GROUP BY strftime('%H', created_at)
            ORDER BY hour ASC
            """
        ).fetchall()

        hourly_map = {r["hour"]: round(r["total"], 2) for r in hourly_rows if r["hour"]}
        # Provide a smooth daily series for 8AM–10PM even when demo invoices span a few hours
        hourly_series = []
        for h in range(8, 23, 2):
            key1 = f"{h:02d}"
            key2 = f"{h + 1:02d}"
            val = hourly_map.get(key1, 0.0) + hourly_map.get(key2, 0.0)
            hourly_series.append({"label": f"{h:02d}:00", "sales": round(val, 2)})

        recent_alerts = conn.execute(
            "SELECT id, alert_type, severity, title, message, is_read, created_at FROM alerts ORDER BY is_read ASC, id DESC LIMIT 4"
        ).fetchall()

        total_sales = float(sales_row["total_sales"])
        total_returns = float(sales_row["total_returns"])
        net_sales = total_sales - total_returns
        net_profit = float(sales_row["gross_profit"]) + float(sales_row["return_profit"])

        return {
            "pharmacy_name": settings.get("pharmacy_name", "صيدلية الأمل الحديثة"),
            "branch_name": settings.get("branch_name", "الفرع الرئيسي"),
            "currency": settings.get("currency", "ج.م"),
            "kpis": {
                "total_sales": round(total_sales, 2),
                "total_returns": round(total_returns, 2),
                "net_sales": round(net_sales, 2),
                "net_profit": round(net_profit, 2),
                "open_drawer_cash": round(float(shift_row["open_drawer_cash"]), 2),
                "total_variance": round(float(shift_row["total_variance"]), 2),
                "open_shifts_count": int(shift_row["open_shifts_count"]),
                "sale_count": int(sales_row["sale_count"]),
                "void_count": int(sales_row["void_count"]),
                "pending_approvals": int(sales_row["pending_approvals"]),
                "low_stock_count": int(inv_row["low_stock_count"]),
                "out_of_stock_count": int(inv_row["out_of_stock_count"]),
                "expiring_count": int(inv_row["expiring_count"]),
                "expired_count": int(inv_row["expired_count"]),
                "suppliers_due": round(float(accounts_row["suppliers_due"]), 2),
                "customers_credit": round(float(accounts_row["customers_credit"]), 2),
                "unread_alerts": int(alerts_row["unread_alerts"]),
                "critical_alerts": int(alerts_row["critical_alerts"]),
                "pending_commands": int(cmd_row["pending_commands"]),
            },
            "hourly_sales": hourly_series,
            "recent_alerts": [dict(a) for a in recent_alerts],
            "agent_status": dict(agent_row) if agent_row else {},
        }
