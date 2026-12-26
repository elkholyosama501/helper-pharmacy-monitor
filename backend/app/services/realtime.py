import asyncio
import json
from typing import Any, Dict, Set

from fastapi import WebSocket


class LiveHub:
    """Tracks connected mobile/web WebSocket clients and broadcasts real-time events."""

    def __init__(self) -> None:
        self._connections: Set[WebSocket] = set()
        self._lock = asyncio.Lock()

    async def connect(self, ws: WebSocket) -> None:
        await ws.accept()
        async with self._lock:
            self._connections.add(ws)

    async def disconnect(self, ws: WebSocket) -> None:
        async with self._lock:
            self._connections.discard(ws)

    async def broadcast(self, event_type: str, data: Dict[str, Any]) -> None:
        payload = json.dumps({"event": event_type, "data": data}, ensure_ascii=False)
        async with self._lock:
            targets = list(self._connections)
        stale = []
        for ws in targets:
            try:
                await ws.send_text(payload)
            except Exception:
                stale.append(ws)
        if stale:
            async with self._lock:
                for ws in stale:
                    self._connections.discard(ws)

    @property
    def client_count(self) -> int:
        return len(self._connections)


hub = LiveHub()
