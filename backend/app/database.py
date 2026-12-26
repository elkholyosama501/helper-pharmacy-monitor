import json
import sqlite3
from contextlib import contextmanager
from typing import Iterator

from .config import DB_PATH, DEFAULT_SETTINGS


def get_connection() -> sqlite3.Connection:
    conn = sqlite3.connect(str(DB_PATH), check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA foreign_keys=ON;")
    return conn


@contextmanager
def db_session() -> Iterator[sqlite3.Connection]:
    conn = get_connection()
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL CHECK(role IN ('owner', 'manager', 'viewer')),
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS employees (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_emp_code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    role_title TEXT NOT NULL,
    phone TEXT DEFAULT '',
    is_active INTEGER NOT NULL DEFAULT 1,
    can_apply_discount INTEGER NOT NULL DEFAULT 1,
    max_discount_pct REAL NOT NULL DEFAULT 10.0,
    can_void_invoice INTEGER NOT NULL DEFAULT 0,
    can_process_return INTEGER NOT NULL DEFAULT 0,
    can_edit_price INTEGER NOT NULL DEFAULT 0,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS shifts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_shift_code TEXT UNIQUE NOT NULL,
    cashier_name TEXT NOT NULL,
    cashier_code TEXT DEFAULT '',
    opened_at TEXT NOT NULL,
    closed_at TEXT,
    status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open', 'closed')),
    opening_cash REAL NOT NULL DEFAULT 0,
    expected_cash REAL NOT NULL DEFAULT 0,
    actual_cash REAL,
    variance REAL,
    cash_sales REAL NOT NULL DEFAULT 0,
    card_sales REAL NOT NULL DEFAULT 0,
    credit_sales REAL NOT NULL DEFAULT 0,
    returns_total REAL NOT NULL DEFAULT 0,
    invoices_count INTEGER NOT NULL DEFAULT 0,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS invoices (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_inv_no TEXT UNIQUE NOT NULL,
    invoice_type TEXT NOT NULL DEFAULT 'sale' CHECK(invoice_type IN ('sale', 'return', 'void')),
    payment_method TEXT NOT NULL DEFAULT 'cash' CHECK(payment_method IN ('cash', 'card', 'credit', 'mixed')),
    cashier_name TEXT NOT NULL,
    customer_name TEXT DEFAULT 'عميل نقدي',
    shift_code TEXT DEFAULT '',
    items_count INTEGER NOT NULL DEFAULT 1,
    subtotal REAL NOT NULL DEFAULT 0,
    discount_amount REAL NOT NULL DEFAULT 0,
    discount_pct REAL NOT NULL DEFAULT 0,
    net_total REAL NOT NULL DEFAULT 0,
    estimated_profit REAL NOT NULL DEFAULT 0,
    approval_status TEXT NOT NULL DEFAULT 'auto_approved' CHECK(approval_status IN ('auto_approved', 'pending', 'approved', 'rejected')),
    notes TEXT DEFAULT '',
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS invoice_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    invoice_id INTEGER NOT NULL,
    item_code TEXT NOT NULL,
    item_name TEXT NOT NULL,
    quantity REAL NOT NULL,
    unit_price REAL NOT NULL,
    discount_pct REAL NOT NULL DEFAULT 0,
    line_total REAL NOT NULL,
    FOREIGN KEY (invoice_id) REFERENCES invoices(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS inventory_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_item_code TEXT UNIQUE NOT NULL,
    barcode TEXT DEFAULT '',
    name_ar TEXT NOT NULL,
    name_en TEXT DEFAULT '',
    category TEXT DEFAULT 'أدوية',
    manufacturer TEXT DEFAULT '',
    unit TEXT DEFAULT 'علبة',
    cost_price REAL NOT NULL DEFAULT 0,
    sale_price REAL NOT NULL DEFAULT 0,
    discount_pct REAL NOT NULL DEFAULT 0,
    stock_qty REAL NOT NULL DEFAULT 0,
    reorder_level REAL NOT NULL DEFAULT 10,
    batch_no TEXT DEFAULT '',
    expiry_date TEXT,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS suppliers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_sup_code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    phone TEXT DEFAULT '',
    balance_due REAL NOT NULL DEFAULT 0,
    total_purchases_month REAL NOT NULL DEFAULT 0,
    last_invoice_date TEXT,
    payment_terms TEXT DEFAULT '30 يوم',
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS purchase_invoices (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_pur_no TEXT UNIQUE NOT NULL,
    supplier_name TEXT NOT NULL,
    supplier_code TEXT DEFAULT '',
    invoice_date TEXT NOT NULL,
    items_count INTEGER NOT NULL DEFAULT 0,
    total_amount REAL NOT NULL DEFAULT 0,
    paid_amount REAL NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'posted' CHECK(status IN ('posted', 'partial', 'unpaid', 'pending_review')),
    due_date TEXT,
    notes TEXT DEFAULT ''
);

CREATE TABLE IF NOT EXISTS customers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    helper_cust_code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    phone TEXT DEFAULT '',
    credit_balance REAL NOT NULL DEFAULT 0,
    credit_limit REAL NOT NULL DEFAULT 2000,
    last_payment_date TEXT,
    last_purchase_date TEXT,
    is_overdue INTEGER NOT NULL DEFAULT 0,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS customer_payments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id INTEGER NOT NULL,
    amount REAL NOT NULL,
    payment_method TEXT NOT NULL DEFAULT 'cash',
    recorded_by TEXT NOT NULL,
    notes TEXT DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS alerts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    alert_type TEXT NOT NULL CHECK(alert_type IN ('void_invoice', 'high_discount', 'drawer_variance', 'expiry', 'low_stock', 'return_pending', 'system', 'command_failed')),
    severity TEXT NOT NULL CHECK(severity IN ('critical', 'warning', 'info')),
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    entity_type TEXT DEFAULT '',
    entity_id TEXT DEFAULT '',
    is_read INTEGER NOT NULL DEFAULT 0,
    dedup_key TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS commands (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    command_type TEXT NOT NULL CHECK(command_type IN (
        'update_price',
        'update_item_discount',
        'approve_invoice',
        'reject_invoice',
        'toggle_employee_status',
        'update_employee_permissions',
        'record_customer_payment',
        'request_full_sync'
    )),
    target_code TEXT NOT NULL,
    payload_json TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'sent', 'executing', 'executed', 'failed', 'cancelled')),
    requested_by TEXT NOT NULL,
    agent_message TEXT DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    executed_at TEXT
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    actor TEXT NOT NULL,
    action TEXT NOT NULL,
    target TEXT DEFAULT '',
    details TEXT DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS settings (
    key TEXT PRIMARY KEY,
    value_json TEXT NOT NULL,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS agent_status (
    id INTEGER PRIMARY KEY CHECK(id = 1),
    agent_name TEXT DEFAULT 'Helper-PC-Main',
    mode TEXT DEFAULT 'demo',
    helper_data_path TEXT DEFAULT '',
    vfpoledb_available INTEGER DEFAULT 0,
    write_enabled INTEGER DEFAULT 0,
    last_heartbeat TEXT,
    last_sync_at TEXT,
    last_sync_summary TEXT DEFAULT '',
    tables_synced INTEGER DEFAULT 0,
    version TEXT DEFAULT '1.0.0'
);

CREATE INDEX IF NOT EXISTS idx_invoices_created ON invoices(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_alerts_read ON alerts(is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_alerts_dedup ON alerts(dedup_key);
CREATE INDEX IF NOT EXISTS idx_commands_status ON commands(status, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_inventory_expiry ON inventory_items(expiry_date);
"""


def init_db() -> None:
    with db_session() as conn:
        conn.executescript(SCHEMA_SQL)
        for key, value in DEFAULT_SETTINGS.items():
            conn.execute(
                "INSERT OR IGNORE INTO settings (key, value_json) VALUES (?, ?)",
                (key, json.dumps(value, ensure_ascii=False)),
            )
        conn.execute(
            """
            INSERT OR IGNORE INTO agent_status
                (id, agent_name, mode, helper_data_path, vfpoledb_available, write_enabled, last_sync_summary)
            VALUES (1, 'Helper-PC-Main', 'demo', 'D:\\Helper\\Data', 0, 0, 'في انتظار أول مزامنة من جهاز الصيدلية')
            """
        )


def get_settings(conn: sqlite3.Connection) -> dict:
    rows = conn.execute("SELECT key, value_json FROM settings").fetchall()
    result = dict(DEFAULT_SETTINGS)
    for row in rows:
        try:
            result[row["key"]] = json.loads(row["value_json"])
        except Exception:
            result[row["key"]] = row["value_json"]
    return result


def log_audit(conn: sqlite3.Connection, actor: str, action: str, target: str = "", details: str = "") -> None:
    conn.execute(
        "INSERT INTO audit_logs (actor, action, target, details) VALUES (?, ?, ?, ?)",
        (actor, action, target, details),
    )
