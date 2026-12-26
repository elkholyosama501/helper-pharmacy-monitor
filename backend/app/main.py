from contextlib import asynccontextmanager

from fastapi import FastAPI, Query, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware

from .auth import decode_access_token
from .config import CORS_ORIGINS, SEED_DEMO_DATA
from .database import init_db
from .routers import (
    accounts,
    alerts,
    auth_routes,
    control,
    dashboard,
    inventory,
    sales,
    sync,
)
from .services.realtime import hub
from .services.seed import seed_if_empty


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    if SEED_DEMO_DATA:
        seed_if_empty()
    yield


app = FastAPI(
    title="Helper Pharmacy Monitor API",
    description="واجهة برمجية لمتابعة والتحكم في برنامج إدارة الصيدلية Helper (Visual FoxPro)",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth_routes.router)
app.include_router(dashboard.router)
app.include_router(sales.router)
app.include_router(inventory.router)
app.include_router(accounts.router)
app.include_router(control.router)
app.include_router(alerts.router)
app.include_router(sync.router)


@app.get("/api/health")
def health():
    return {
        "status": "ok",
        "service": "helper-pharmacy-monitor",
        "version": "1.0.0",
        "ws_clients": hub.client_count,
    }


@app.websocket("/ws/live")
async def websocket_live(ws: WebSocket, token: str = Query(default="")):
    # Require valid JWT token to subscribe to live pharmacy events
    if token:
        try:
            decode_access_token(token)
        except Exception:
            await ws.close(code=4401)
            return
    else:
        await ws.close(code=4401)
        return

    await hub.connect(ws)
    try:
        while True:
            msg = await ws.receive_text()
            if msg == "ping":
                await ws.send_text('{"event":"pong","data":{}}')
    except WebSocketDisconnect:
        await hub.disconnect(ws)
    except Exception:
        await hub.disconnect(ws)
