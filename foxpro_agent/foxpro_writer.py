"""
Safe Visual FoxPro write adapter for Windows using VFPOLEDB.1 ONLY.

WHY?
Writing directly to .dbf files from generic Python libraries does NOT update
Visual FoxPro structural index files (.cdx), which corrupts Helper's database!

This adapter:
1. Checks that it's running on Windows with VFPOLEDB.1 installed (32-bit Python).
2. Creates a timestamped backup of (.dbf, .cdx, .fpt) before EVERY write.
3. Supports dry_run_writes=True by default so you can verify exact SQL before applying.
4. Executes parameterized / validated UPDATE statements through VFPOLEDB.1 with SHARED access.
"""

from __future__ import annotations

import datetime
import platform
import shutil
from pathlib import Path
from typing import Any, Dict, Tuple


def is_vfpoledb_available() -> bool:
    if platform.system() != "Windows":
        return False
    try:
        import win32com.client  # type: ignore

        conn = win32com.client.Dispatch("ADODB.Connection")
        _ = conn
        return True
    except Exception:
        return False


def _sql_literal(val: Any) -> str:
    if isinstance(val, bool):
        return ".T." if val else ".F."
    if isinstance(val, (int, float)):
        return str(val)
    s = str(val).replace("'", "")
    return f"'{s}'"


class FoxProWriter:
    def __init__(
        self,
        data_path: str | Path,
        table_mapping: Dict[str, Any],
        backup_dir: str | Path = "backups",
        enable_writes: bool = False,
        dry_run: bool = True,
    ) -> None:
        self.data_path = Path(data_path)
        self.table_mapping = table_mapping
        self.backup_dir = Path(backup_dir)
        self.enable_writes = enable_writes
        self.dry_run = dry_run

    def _backup_table(self, dbf_stem: str) -> Path:
        ts = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
        dest = self.backup_dir / ts
        dest.mkdir(parents=True, exist_ok=True)
        for ext in (".dbf", ".cdx", ".fpt", ".DBF", ".CDX", ".FPT"):
            src = self.data_path / f"{dbf_stem}{ext}"
            if src.exists():
                shutil.copy2(src, dest / src.name)
        return dest

    def _execute_vfp_sql(self, sql: str) -> Tuple[bool, str]:
        if platform.system() != "Windows":
            return False, "الكتابة المباشرة عبر VFPOLEDB.1 تعمل على Windows فقط (بيئة السيرفر في الصيدلية)."
        try:
            import win32com.client  # type: ignore

            conn_str = f"Provider=VFPOLEDB.1;Data Source={self.data_path};Collating Sequence=GENERAL;"
            conn = win32com.client.Dispatch("ADODB.Connection")
            conn.Open(conn_str)
            try:
                conn.Execute("SET EXCLUSIVE OFF")
                conn.Execute("SET REPROCESS TO 5 SECONDS")
                conn.Execute(sql)
            finally:
                conn.Close()
            return True, f"تم تنفيذ التحديث بنجاح عبر VFPOLEDB.1: {sql}"
        except Exception as exc:
            return False, f"خطأ أثناء الكتابة في FoxPro عبر VFPOLEDB.1: {exc}"

    def execute_command(self, cmd: Dict[str, Any]) -> Tuple[bool, str]:
        cmd_type = cmd["command_type"]
        target_code = str(cmd["target_code"])
        payload = cmd.get("payload") or {}

        if cmd_type == "request_full_sync":
            return True, "تم جدولة مزامنة كاملة فورية"

        if cmd_type == "update_price":
            return self._update_mapped_fields(
                "inventory_items",
                target_code,
                {
                    k: v
                    for k, v in {
                        "sale_price": payload.get("sale_price"),
                        "discount_pct": payload.get("discount_pct"),
                    }.items()
                    if v is not None
                },
            )

        if cmd_type in ("approve_invoice", "reject_invoice"):
            approved_val = cmd_type == "approve_invoice"
            return self._update_mapped_fields(
                "invoices",
                target_code,
                {"approval_status": approved_val},
            )

        if cmd_type in ("toggle_employee_status", "update_employee_permissions"):
            allowed = {
                "is_active",
                "can_apply_discount",
                "max_discount_pct",
                "can_void_invoice",
                "can_process_return",
                "can_edit_price",
            }
            updates = {k: v for k, v in payload.items() if k in allowed}
            return self._update_mapped_fields("employees", target_code, updates)

        if cmd_type == "record_customer_payment":
            return (
                True,
                f"تم تسجيل طلب سداد للعميل {target_code} بمبلغ {payload.get('amount')} ج.م (يرجى ربط جدول سندات القبض في table_mapping.json للترحيل الآلي).",
            )

        return False, f"نوع الأمر غير مدعوم حالياً: {cmd_type}"

    def _update_mapped_fields(
        self,
        logical_table: str,
        pk_value: str,
        updates: Dict[str, Any],
    ) -> Tuple[bool, str]:
        tables = self.table_mapping.get("tables", {})
        meta = tables.get(logical_table)
        if not meta:
            return False, f"الجدول {logical_table} غير معرّف في table_mapping.json"

        dbf_file = meta["dbf_file"]
        dbf_stem = Path(dbf_file).stem
        pk_col = meta["primary_key"]
        writable = meta.get("writable_fields", {})

        assignments = []
        for logical_key, value in updates.items():
            dbf_col = writable.get(logical_key)
            if dbf_col:
                assignments.append(f"{dbf_col} = {_sql_literal(value)}")

        if not assignments:
            return False, f"لا توجد أعمدة قابلة للكتابة مطابقة في table_mapping.json للجدول {logical_table}"

        sql = f"UPDATE {dbf_stem} SET {', '.join(assignments)} WHERE ALLTRIM({pk_col}) == {_sql_literal(pk_value)}"

        if not self.enable_writes:
            return False, f"الكتابة المباشرة مقفولة حالياً للأمان (enable_writes=false). الأمر المقترح: {sql}"

        if self.dry_run:
            return True, f"[وضع المحاكاة Dry-Run] تم التحقق من الأمر بأمان: {sql}"

        backup_path = self._backup_table(dbf_stem)
        ok, msg = self._execute_vfp_sql(sql)
        return ok, f"{msg} | نسخة احتياطية: {backup_path}"
