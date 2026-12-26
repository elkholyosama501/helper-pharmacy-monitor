from fastapi import APIRouter, Depends, HTTPException, status

from ..auth import (
    create_access_token,
    get_current_user,
    hash_password,
    require_roles,
    verify_password,
)
from ..database import db_session, log_audit
from ..schemas import CreateUserRequest, LoginRequest

router = APIRouter(prefix="/api/auth", tags=["auth"])


@router.post("/login")
def login(payload: LoginRequest):
    with db_session() as conn:
        user = conn.execute(
            "SELECT id, username, full_name, password_hash, role, is_active FROM users WHERE username = ?",
            (payload.username.strip(),),
        ).fetchone()
        if not user or not verify_password(payload.password, user["password_hash"]):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="اسم المستخدم أو كلمة المرور غير صحيحة",
            )
        if not user["is_active"]:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="هذا الحساب موقوف حالياً",
            )
        log_audit(conn, user["full_name"], "تسجيل دخول", user["username"], "دخول من التطبيق")

    token = create_access_token(
        user_id=user["id"],
        username=user["username"],
        role=user["role"],
        full_name=user["full_name"],
    )
    return {
        "access_token": token,
        "token_type": "bearer",
        "user": {
            "id": user["id"],
            "username": user["username"],
            "full_name": user["full_name"],
            "role": user["role"],
        },
    }


@router.get("/me")
def me(current_user: dict = Depends(get_current_user)):
    return current_user


@router.get("/users")
def list_users(current_user: dict = Depends(require_roles("owner"))):
    with db_session() as conn:
        rows = conn.execute(
            "SELECT id, username, full_name, role, is_active, created_at FROM users ORDER BY id ASC"
        ).fetchall()
    return [dict(r) for r in rows]


@router.post("/users", status_code=status.HTTP_201_CREATED)
def create_user(payload: CreateUserRequest, current_user: dict = Depends(require_roles("owner"))):
    with db_session() as conn:
        exists = conn.execute(
            "SELECT id FROM users WHERE username = ?", (payload.username.strip(),)
        ).fetchone()
        if exists:
            raise HTTPException(status_code=400, detail="اسم المستخدم مستخدم بالفعل")
        cur = conn.execute(
            "INSERT INTO users (username, full_name, password_hash, role) VALUES (?, ?, ?, ?)",
            (
                payload.username.strip(),
                payload.full_name.strip(),
                hash_password(payload.password),
                payload.role,
            ),
        )
        log_audit(
            conn,
            current_user["full_name"],
            "إنشاء مستخدم للتطبيق",
            payload.username,
            f"الصلاحية: {payload.role}",
        )
        row = conn.execute(
            "SELECT id, username, full_name, role, is_active, created_at FROM users WHERE id = ?",
            (cur.lastrowid,),
        ).fetchone()
    return dict(row)
