from typing import Any, Dict, List, Optional
from pydantic import BaseModel, Field


class LoginRequest(BaseModel):
    username: str
    password: str


class CreateUserRequest(BaseModel):
    username: str = Field(min_length=3, max_length=50)
    full_name: str = Field(min_length=2, max_length=100)
    password: str = Field(min_length=6, max_length=100)
    role: str = Field(pattern="^(owner|manager|viewer)$")


class PriceUpdateRequest(BaseModel):
    sale_price: float = Field(gt=0)
    discount_pct: Optional[float] = Field(default=None, ge=0, le=100)
    note: str = ""


class InvoiceDecisionRequest(BaseModel):
    note: str = ""


class EmployeePermissionsUpdate(BaseModel):
    is_active: Optional[bool] = None
    can_apply_discount: Optional[bool] = None
    max_discount_pct: Optional[float] = Field(default=None, ge=0, le=100)
    can_void_invoice: Optional[bool] = None
    can_process_return: Optional[bool] = None
    can_edit_price: Optional[bool] = None


class CustomerPaymentRequest(BaseModel):
    amount: float = Field(gt=0)
    payment_method: str = Field(default="cash", pattern="^(cash|card|bank_transfer|vodafone_cash)$")
    notes: str = ""


class SettingsUpdateRequest(BaseModel):
    pharmacy_name: Optional[str] = None
    branch_name: Optional[str] = None
    max_discount_pct: Optional[float] = Field(default=None, ge=0, le=100)
    drawer_variance_limit: Optional[float] = Field(default=None, ge=0)
    expiry_warning_days: Optional[int] = Field(default=None, ge=7, le=365)
    low_stock_threshold: Optional[int] = Field(default=None, ge=1, le=1000)
    notify_voided_invoice: Optional[bool] = None
    notify_high_discount: Optional[bool] = None
    notify_drawer_variance: Optional[bool] = None
    notify_expiry: Optional[bool] = None
    notify_low_stock: Optional[bool] = None
    require_owner_approval_for_returns: Optional[bool] = None
    require_owner_approval_for_price_edit: Optional[bool] = None


class AgentHeartbeat(BaseModel):
    agent_name: str = "Helper-PC-Main"
    mode: str = "foxpro_live"
    helper_data_path: str = ""
    vfpoledb_available: bool = False
    write_enabled: bool = False
    tables_synced: int = 0
    summary: str = ""
    version: str = "1.0.0"


class SyncPushPayload(BaseModel):
    invoices: List[Dict[str, Any]] = []
    shifts: List[Dict[str, Any]] = []
    inventory_items: List[Dict[str, Any]] = []
    suppliers: List[Dict[str, Any]] = []
    purchase_invoices: List[Dict[str, Any]] = []
    customers: List[Dict[str, Any]] = []
    employees: List[Dict[str, Any]] = []
    summary: str = ""


class CommandResultRequest(BaseModel):
    status: str = Field(pattern="^(executing|executed|failed)$")
    message: str = ""
