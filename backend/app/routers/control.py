import json

from fastapi import APIRouter, Depends, HTTPException

from ..auth import get_current_user, require_roles
from ..database import db_session, get_settings, log_audit
from ..schemas import EmployeePermissionsUpdate, SettingsUpdateRequest
from ..services.realtime import hub

router = APIRouter(prefix="/api/control", tags=["control"])


@router.get("/employees")
def list_employees(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM employees ORDER BY id ASC").fetchall()
    return [dict(r) for r in rows]


@router.put("/employees/{emp_code}")
async def update_employee_permissions(
    emp_code: str,
    payload: EmployeePermissionsUpdate,
    current_user: dict = Depends(require_roles("owner")),
):
    with db_session() as conn:
        emp = conn.execute(
            "SELECT * FROM employees WHERE helper_emp_code = ?", (emp_code,)
        ).fetchone()
        if not emp:
            raise HTTPException(status_code=404, detail="الموظف غير موجود")

        updates = payload.model_dump(exclude_none=True)
        if not updates:
            return dict(emp)

        set_clauses = []
        values = []
        for k, v in updates.items():
            set_clauses.append(f"{k} = ?")
            values.append(int(v) if isinstance(v, bool) else v)
        set_clauses.append("updated_at = datetime('now')")
        values.append(emp_code)

        conn.execute(
            f"UPDATE employees SET {', '.join(set_clauses)} WHERE helper_emp_code = ?",
            values,
        )

        cmd_type = "toggle_employee_status" if set(updates.keys()) == {"is_active"} else "update_employee_permissions"
        cur = conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES (?, ?, ?, 'pending', ?, 'في انتظار تحديث الصلاحية في برنامج Helper')
            """,
            (
                cmd_type,
                emp_code,
                json.dumps({"name": emp["name"], **updates}, ensure_ascii=False),
                current_user["full_name"],
            ),
        )
        cmd_id = cur.lastrowid
        log_audit(
            conn,
            current_user["full_name"],
            "تعديل صلاحيات موظف",
            f"{emp['name']} ({emp_code})",
            json.dumps(updates, ensure_ascii=False),
        )
        updated = dict(conn.execute("SELECT * FROM employees WHERE helper_emp_code = ?", (emp_code,)).fetchone())

    await hub.broadcast("employee_updated", updated)
    return {"employee": updated, "command_id": cmd_id}


@router.get("/commands")
def list_commands(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM commands ORDER BY id DESC LIMIT 100").fetchall()
    result = []
    for r in rows:
        item = dict(r)
        try:
            item["payload"] = json.loads(item["payload_json"])
        except Exception:
            item["payload"] = {}
        result.append(item)
    return result


@router.post("/commands/request-sync")
async def request_full_sync(current_user: dict = Depends(require_roles("owner", "manager"))):
    with db_session() as conn:
        cur = conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES ('request_full_sync', 'ALL', '{"reason":"manual"}', 'pending', ?, 'تم طلب مزامنة فورية كاملة من Helper')
            """,
            (current_user["full_name"],),
        )
        cmd_id = cur.lastrowid
        log_audit(conn, current_user["full_name"], "طلب مزامنة فورية", "Helper Agent", "مزامنة كاملة")
        cmd = dict(conn.execute("SELECT * FROM commands WHERE id = ?", (cmd_id,)).fetchone())

    await hub.broadcast("command_created", cmd)
    return cmd


@router.post("/commands/{cmd_id}/cancel")
async def cancel_command(cmd_id: int, current_user: dict = Depends(require_roles("owner"))):
    with db_session() as conn:
        cmd = conn.execute("SELECT * FROM commands WHERE id = ?", (cmd_id,)).fetchone()
        if not cmd:
            raise HTTPException(status_code=404, detail="الأمر غير موجود")
        if cmd["status"] not in ("pending", "sent"):
            raise HTTPException(status_code=400, detail="لا يمكن إلغاء أمر تم تنفيذه أو قيد التنفيذ")
        conn.execute(
            "UPDATE commands SET status = 'cancelled', agent_message = 'تم الإلغاء بواسطة المالك' WHERE id = ?",
            (cmd_id,),
        )
        log_audit(conn, current_user["full_name"], "إلغاء أمر تحكم", f"CMD-{cmd_id}", cmd["command_type"])
        updated = dict(conn.execute("SELECT * FROM commands WHERE id = ?", (cmd_id,)).fetchone())
    return updated


@router.get("/audit-logs")
def list_audit_logs(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        rows = conn.execute("SELECT * FROM audit_logs ORDER BY id DESC LIMIT 100").fetchall()
    return [dict(r) for r in rows]


@router.get("/settings")
def read_settings(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        return get_settings(conn)


@router.put("/settings")
async def update_settings(
    payload: SettingsUpdateRequest,
    current_user: dict = Depends(require_roles("owner")),
):
    updates = payload.model_dump(exclude_none=True)
    with db_session() as conn:
        for k, v in updates.items():
            conn.execute(
                """
                INSERT INTO settings (key, value_json, updated_at)
                VALUES (?, ?, datetime('now'))
                ON CONFLICT(key) DO UPDATE SET value_json = excluded.value_json, updated_at = datetime('now')
                """,
                (k, json.dumps(v, ensure_ascii=False)),
            )
        log_audit(conn, current_user["full_name"], "تعديل إعدادات التنبيهات", "Settings", json.dumps(updates, ensure_ascii=False))
        result = get_settings(conn)

    await hub.broadcast("settings_updated", result)
    return result
