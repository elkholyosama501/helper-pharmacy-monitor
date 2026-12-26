import os
import tempfile
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

# Isolate DB per test module run
_tmp_dir = tempfile.TemporaryDirectory()
os.environ["HELPER_DATA_DIR"] = _tmp_dir.name
os.environ["HELPER_DB_PATH"] = str(Path(_tmp_dir.name) / "test.db")
os.environ["HELPER_AGENT_API_KEY"] = "test-agent-key"
os.environ["HELPER_SEED_DEMO"] = "true"

from app.main import app  # noqa: E402


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as c:
        yield c


def _login(client: TestClient, username: str, password: str) -> str:
    res = client.post("/api/auth/login", json={"username": username, "password": password})
    assert res.status_code == 200, res.text
    return res.json()["access_token"]


def test_health(client):
    res = client.get("/api/health")
    assert res.status_code == 200
    assert res.json()["status"] == "ok"


def test_auth_and_rbac(client):
    owner_token = _login(client, "owner", "admin123")
    viewer_token = _login(client, "viewer", "viewer123")

    # Viewer can read dashboard
    dash = client.get("/api/dashboard/summary", headers={"Authorization": f"Bearer {viewer_token}"})
    assert dash.status_code == 200
    assert dash.json()["kpis"]["sale_count"] > 0

    # Viewer CANNOT update prices or employee permissions
    deny_price = client.put(
        "/api/inventory/items/ITM-1001/price",
        json={"sale_price": 45.0},
        headers={"Authorization": f"Bearer {viewer_token}"},
    )
    assert deny_price.status_code == 403

    # Owner CAN update price and it queues a command for the FoxPro agent
    ok_price = client.put(
        "/api/inventory/items/ITM-1001/price",
        json={"sale_price": 42.5, "discount_pct": 2.0, "note": "تعديل سعر رسمي"},
        headers={"Authorization": f"Bearer {owner_token}"},
    )
    assert ok_price.status_code == 200
    assert ok_price.json()["item"]["sale_price"] == 42.5
    assert ok_price.json()["command_id"] > 0


def test_foxpro_agent_sync_and_command_loop(client):
    headers_agent = {"X-Agent-Key": "test-agent-key"}

    # Bad agent key rejected
    bad = client.post("/api/sync/heartbeat", json={"agent_name": "X"}, headers={"X-Agent-Key": "wrong"})
    assert bad.status_code == 401

    # Valid heartbeat
    hb = client.post(
        "/api/sync/heartbeat",
        json={
            "agent_name": "Pharmacy-Server-1",
            "mode": "foxpro_live",
            "helper_data_path": "D:\\Helper\\Data",
            "vfpoledb_available": True,
            "write_enabled": True,
            "tables_synced": 5,
            "summary": "مزامنة ناجحة",
        },
        headers=headers_agent,
    )
    assert hb.status_code == 200

    # Push a voided invoice -> should trigger critical alert automatically
    push = client.post(
        "/api/sync/push",
        json={
            "invoices": [
                {
                    "helper_inv_no": "INV-TEST-VOID-1",
                    "invoice_type": "void",
                    "payment_method": "cash",
                    "cashier_name": "د. كريم",
                    "net_total": 550.0,
                    "discount_pct": 0.0,
                    "created_at": "2026-12-25 18:00:00",
                }
            ],
            "inventory_items": [
                {
                    "helper_item_code": "ITM-TEST-99",
                    "name_ar": "دواء تجريبي نافد",
                    "stock_qty": 0,
                    "reorder_level": 5,
                    "sale_price": 100.0,
                    "expiry_date": "2027-01-05",
                }
            ],
        },
        headers=headers_agent,
    )
    assert push.status_code == 200
    assert push.json()["new_alerts_count"] >= 2

    # Pull pending commands and mark executed
    pending = client.get("/api/sync/commands/pending", headers=headers_agent)
    assert pending.status_code == 200
    cmds = pending.json()["commands"]
    assert len(cmds) >= 1

    cmd_id = cmds[0]["id"]
    res = client.post(
        f"/api/sync/commands/{cmd_id}/result",
        json={"status": "executed", "message": "تم التحديث في FoxPro بنجاح"},
        headers=headers_agent,
    )
    assert res.status_code == 200
    assert res.json()["command"]["status"] == "executed"


def test_approve_return_and_customer_payment(client):
    owner_token = _login(client, "owner", "admin123")
    headers = {"Authorization": f"Bearer {owner_token}"}

    # Approve pending return invoice
    app_res = client.post("/api/sales/invoices/INV-90479/approve", json={"note": "موافقة المالك"}, headers=headers)
    assert app_res.status_code == 200
    assert app_res.json()["invoice"]["approval_status"] == "approved"

    # Record customer credit payment
    pay_res = client.post(
        "/api/accounts/customers/CUST-02/payment",
        json={"amount": 500.0, "payment_method": "vodafone_cash", "notes": "تحويل فودافون كاش"},
        headers=headers,
    )
    assert pay_res.status_code == 200
    assert pay_res.json()["customer"]["credit_balance"] == 2350.0


def test_alerts_and_settings(client):
    owner_token = _login(client, "owner", "admin123")
    headers = {"Authorization": f"Bearer {owner_token}"}

    alerts = client.get("/api/alerts?unread_only=true", headers=headers)
    assert alerts.status_code == 200
    assert len(alerts.json()) > 0

    first_id = alerts.json()[0]["id"]
    assert client.post(f"/api/alerts/{first_id}/read", headers=headers).status_code == 200

    settings = client.put("/api/control/settings", json={"max_discount_pct": 12.5}, headers=headers)
    assert settings.status_code == 200
    assert settings.json()["max_discount_pct"] == 12.5
