import os
import secrets
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = Path(os.getenv("HELPER_DATA_DIR", BASE_DIR / "data"))
DATA_DIR.mkdir(parents=True, exist_ok=True)

DB_PATH = Path(os.getenv("HELPER_DB_PATH", DATA_DIR / "helper_monitor.db"))

# Production deployments should always set explicit env vars.
JWT_SECRET = os.getenv("HELPER_JWT_SECRET", "helper-dev-secret-change-in-prod-9f2c8b1a7e4d")
JWT_ALGORITHM = "HS256"
JWT_EXPIRE_HOURS = int(os.getenv("HELPER_JWT_EXPIRE_HOURS", "72"))

# Shared secret used by the Windows Visual FoxPro Sync Agent to push data and pull commands.
AGENT_API_KEY = os.getenv("HELPER_AGENT_API_KEY", "helper-agent-key-change-me-2026")

# Seed demo pharmacy data automatically when database is empty
SEED_DEMO_DATA = os.getenv("HELPER_SEED_DEMO", "true").lower() in ("1", "true", "yes")

# Default alert thresholds (editable from the mobile app)
DEFAULT_SETTINGS = {
    "pharmacy_name": "صيدلية الأمل الحديثة",
    "branch_name": "الفرع الرئيسي - مدينة نصر",
    "currency": "ج.م",
    "max_discount_pct": 15.0,
    "drawer_variance_limit": 50.0,
    "expiry_warning_days": 90,
    "low_stock_threshold": 10,
    "notify_voided_invoice": True,
    "notify_high_discount": True,
    "notify_drawer_variance": True,
    "notify_expiry": True,
    "notify_low_stock": True,
    "require_owner_approval_for_returns": True,
    "require_owner_approval_for_price_edit": False,
}

CORS_ORIGINS = [
    origin.strip()
    for origin in os.getenv("HELPER_CORS_ORIGINS", "*").split(",")
    if origin.strip()
]

def generate_agent_key() -> str:
    return "hpa_" + secrets.token_urlsafe(24)
