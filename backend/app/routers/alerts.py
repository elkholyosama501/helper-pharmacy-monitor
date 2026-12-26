from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query

from ..auth import get_current_user
from ..database import db_session

router = APIRouter(prefix="/api/alerts", tags=["alerts"])


@router.get("")
def list_alerts(
    severity: Optional[str] = Query(default=None),
    unread_only: bool = Query(default=False),
    current_user: dict = Depends(get_current_user),
):
    query = "SELECT * FROM alerts WHERE 1=1"
    params = []
    if severity and severity != "all":
        query += " AND severity = ?"
        params.append(severity)
    if unread_only:
        query += " AND is_read = 0"
    query += " ORDER BY is_read ASC, id DESC LIMIT 150"

    with db_session() as conn:
        rows = conn.execute(query, params).fetchall()
    return [dict(r) for r in rows]


@router.post("/{alert_id}/read")
def mark_read(alert_id: int, current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        row = conn.execute("SELECT id FROM alerts WHERE id = ?", (alert_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="التنبيه غير موجود")
        conn.execute("UPDATE alerts SET is_read = 1 WHERE id = ?", (alert_id,))
    return {"ok": True, "id": alert_id}


@router.post("/mark-all-read")
def mark_all_read(current_user: dict = Depends(get_current_user)):
    with db_session() as conn:
        conn.execute("UPDATE alerts SET is_read = 1 WHERE is_read = 0")
    return {"ok": True}
