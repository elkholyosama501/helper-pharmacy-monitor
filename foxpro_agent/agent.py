"""
Helper Pharmacy Monitor - Windows Visual FoxPro Sync Agent.

Runs silently on the main pharmacy Windows PC alongside Helper:
- Connects OUTBOUND over HTTPS (no router port forwarding needed!).
- Reads Helper's .dbf tables safely via snapshot copy (read-only).
- Pushes invoices, shifts, inventory, suppliers, customers, and employees to the API.
- Polls remote control commands from the owner's Android app and executes them
  safely via VFPOLEDB.1 (with automatic backups and optional dry-run mode).
"""

from __future__ import annotations

import json
import logging
import time
from pathlib import Path
from typing import Any, Dict, List

import requests

from foxpro_reader import find_dbf_case_insensitive, read_dbf_records
from foxpro_writer import FoxProWriter, is_vfpoledb_available

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
logger = logging.getLogger("helper-agent")


def load_json(path: Path) -> Dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def map_records(raw_rows: List[Dict[str, Any]], col_map: Dict[str, str]) -> List[Dict[str, Any]]:
    mapped: List[Dict[str, Any]] = []
    for row in raw_rows:
        out: Dict[str, Any] = {}
        for api_key, dbf_col in col_map.items():
            # Case-insensitive lookup in DBF field dict
            for k, v in row.items():
                if k.upper() == dbf_col.upper():
                    out[api_key] = v
                    break
        if out:
            mapped.append(out)
    return mapped


class HelperSyncAgent:
    def __init__(self, config_path: Path) -> None:
        self.config = load_json(config_path)
        self.server_url = self.config["server_url"].rstrip("/")
        self.headers = {
            "X-Agent-Key": self.config["agent_api_key"],
            "Content-Type": "application/json",
        }
        self.data_path = Path(self.config["helper_data_path"])
        self.encoding = self.config.get("encoding", "cp1256")
        self.use_snapshot = bool(self.config.get("use_snapshot_copy", True))

        mapping_file = Path(self.config.get("table_mapping_file", "table_mapping.json"))
        if not mapping_file.is_absolute():
            mapping_file = config_path.parent / mapping_file
        self.mapping = load_json(mapping_file)

        self.writer = FoxProWriter(
            data_path=self.data_path,
            table_mapping=self.mapping,
            backup_dir=config_path.parent / self.config.get("backup_dir", "backups"),
            enable_writes=bool(self.config.get("enable_writes", False)),
            dry_run=bool(self.config.get("dry_run_writes", True)),
        )
        self.vfpoledb_ok = is_vfpoledb_available()

    def build_snapshot(self) -> Dict[str, Any]:
        payload: Dict[str, Any] = {}
        tables = self.mapping.get("tables", {})
        synced = 0
        for logical_name, meta in tables.items():
            dbf_path = find_dbf_case_insensitive(self.data_path, meta["dbf_file"])
            if not dbf_path:
                logger.warning("لم يتم العثور على الملف %s داخل %s", meta["dbf_file"], self.data_path)
                continue
            try:
                _, raw_rows = read_dbf_records(
                    dbf_path,
                    encoding=self.encoding,
                    use_snapshot_copy=self.use_snapshot,
                )
                payload[logical_name] = map_records(raw_rows, meta["columns"])
                synced += 1
                logger.info("تم قراءة %d سجل من %s", len(payload[logical_name]), dbf_path.name)
            except Exception as exc:
                logger.error("خطأ أثناء قراءة %s: %s", dbf_path.name, exc)
        payload["summary"] = f"تمت مزامنة {synced} جدول من مجلد Helper ({self.data_path})"
        return payload

    def send_heartbeat(self, tables_synced: int, summary: str = "") -> None:
        body = {
            "agent_name": self.config.get("agent_name", "Helper-PC-Main"),
            "mode": "foxpro_live",
            "helper_data_path": str(self.data_path),
            "vfpoledb_available": self.vfpoledb_ok,
            "write_enabled": self.writer.enable_writes and not self.writer.dry_run,
            "tables_synced": tables_synced,
            "summary": summary or "الوكيل يعمل بصورة طبيعية",
            "version": "1.0.0",
        }
        r = requests.post(f"{self.server_url}/api/sync/heartbeat", headers=self.headers, json=body, timeout=15)
        r.raise_for_status()

    def sync_once(self) -> int:
        snapshot = self.build_snapshot()
        r = requests.post(f"{self.server_url}/api/sync/push", headers=self.headers, json=snapshot, timeout=30)
        r.raise_for_status()
        res = r.json()
        counts = res.get("counts", {})
        tables_synced = sum(1 for v in counts.values() if v > 0)
        logger.info("نجحت المزامنة: %s | تنبيهات جديدة: %d", counts, res.get("new_alerts_count", 0))
        return tables_synced

    def poll_and_execute_commands(self) -> bool:
        force_sync = False
        r = requests.get(f"{self.server_url}/api/sync/commands/pending", headers=self.headers, timeout=15)
        r.raise_for_status()
        commands = r.json().get("commands", [])
        for cmd in commands:
            cmd_id = cmd["id"]
            logger.info("استلام أمر #%d: %s -> %s", cmd_id, cmd["command_type"], cmd["target_code"])
            ok, message = self.writer.execute_command(cmd)
            if cmd["command_type"] == "request_full_sync":
                force_sync = True
            requests.post(
                f"{self.server_url}/api/sync/commands/{cmd_id}/result",
                headers=self.headers,
                json={"status": "executed" if ok else "failed", "message": message},
                timeout=15,
            )
            logger.info("نتيجة الأمر #%d: %s | %s", cmd_id, "تم" if ok else "فشل", message)
        return force_sync

    def run_forever(self) -> None:
        sync_every = int(self.config.get("sync_interval_seconds", 15))
        poll_every = int(self.config.get("command_poll_interval_seconds", 5))
        last_sync = 0.0

        logger.info("تشغيل وكيل Helper Monitor | السيرفر: %s | مجلد Helper: %s", self.server_url, self.data_path)
        while True:
            try:
                now = time.monotonic()
                force_sync = self.poll_and_execute_commands()
                if force_sync or (now - last_sync) >= sync_every:
                    tables_synced = self.sync_once()
                    self.send_heartbeat(tables_synced)
                    last_sync = now
            except Exception as exc:
                logger.error("تعذر الاتصال بالسيرفر أو قراءة DBF: %s", exc)
            time.sleep(poll_every)


if __name__ == "__main__":
    cfg = Path(__file__).parent / "config.json"
    if not cfg.exists():
        cfg = Path(__file__).parent / "config.example.json"
        logger.warning("لم يتم العثور على config.json — سيتم استخدام config.example.json")
    HelperSyncAgent(cfg).run_forever()
