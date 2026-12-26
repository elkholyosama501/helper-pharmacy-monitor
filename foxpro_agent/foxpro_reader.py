"""
Safe, read-only Visual FoxPro / dBase (.dbf) reader.

Key safety guarantees for Helper pharmacy systems:
- NEVER opens .dbf files in write mode.
- Optionally copies a temporary snapshot before reading so Helper never hits file-lock conflicts.
- Skips deleted FoxPro records (deletion flag 0x2A '*').
- Supports Windows-1256 (cp1256) Arabic text decoding cleanly.
- Zero external C dependencies (pure Python struct parser).
"""

from __future__ import annotations

import datetime
import shutil
import struct
import tempfile
from pathlib import Path
from typing import Any, Dict, List, Tuple


def _decode_text(raw: bytes, encoding: str) -> str:
    cleaned = raw.split(b"\x00", 1)[0].strip()
    if not cleaned:
        return ""
    for enc in (encoding, "cp1256", "utf-8", "latin-1"):
        try:
            return cleaned.decode(enc).strip()
        except Exception:
            continue
    return cleaned.decode("latin-1", errors="replace").strip()


def _parse_field_value(field_type: str, raw: bytes, encoding: str) -> Any:
    if field_type == "C":  # Character
        return _decode_text(raw, encoding)
    if field_type in ("N", "F"):  # Numeric / Float
        txt = raw.decode("ascii", errors="ignore").strip()
        if not txt:
            return 0.0
        try:
            return float(txt)
        except ValueError:
            return 0.0
    if field_type == "I":  # Visual FoxPro 4-byte integer
        if len(raw) == 4:
            return struct.unpack("<i", raw)[0]
        return 0
    if field_type == "B":  # Visual FoxPro 8-byte double
        if len(raw) == 8:
            return struct.unpack("<d", raw)[0]
        return 0.0
    if field_type == "Y":  # Visual FoxPro 8-byte currency (scaled by 10000)
        if len(raw) == 8:
            return struct.unpack("<q", raw)[0] / 10000.0
        return 0.0
    if field_type == "L":  # Logical
        ch = raw.decode("ascii", errors="ignore").strip().upper()
        return ch in ("T", "Y", "1")
    if field_type == "D":  # Date YYYYMMDD
        txt = raw.decode("ascii", errors="ignore").strip()
        if len(txt) == 8 and txt.isdigit():
            try:
                return f"{txt[0:4]}-{txt[4:6]}-{txt[6:8]}"
            except Exception:
                return None
        return None
    if field_type == "T":  # Visual FoxPro DateTime (julian day + ms)
        if len(raw) == 8:
            julian, ms = struct.unpack("<II", raw)
            if julian == 0:
                return None
            try:
                # Julian Day Number to Gregorian calendar
                l = julian + 68569
                n = (4 * l) // 146097
                l = l - (146097 * n + 3) // 4
                i = (4000 * (l + 1)) // 1461001
                l = l - (1461 * i) // 4 + 31
                j = (80 * l) // 2447
                day = l - (2447 * j) // 80
                l = j // 11
                month = j + 2 - 12 * l
                year = 100 * (n - 49) + i + l
                sec = ms // 1000
                return datetime.datetime(year, month, day, sec // 3600, (sec % 3600) // 60, sec % 60).strftime(
                    "%Y-%m-%d %H:%M:%S"
                )
            except Exception:
                return None
        return None
    return _decode_text(raw, encoding)


def read_dbf_schema(dbf_path: str | Path, encoding: str = "cp1256") -> Dict[str, Any]:
    path = Path(dbf_path)
    with open(path, "rb") as f:
        header = f.read(32)
        if len(header) < 32:
            raise ValueError(f"ملف DBF تالف أو فارغ: {path}")
        version, yy, mm, dd, num_records, header_len, record_len = struct.unpack("<BBBBIHH", header[:12])
        fields: List[Dict[str, Any]] = []
        while True:
            desc = f.read(32)
            if not desc or desc[0] == 0x0D:
                break
            name = _decode_text(desc[0:11], "ascii")
            ftype = chr(desc[11])
            flen = desc[16]
            fdec = desc[17]
            if name:
                fields.append({"name": name, "type": ftype, "length": flen, "decimals": fdec})

    year = (2000 + yy) if yy < 80 else (1900 + yy)
    return {
        "file": path.name,
        "path": str(path),
        "version_byte": hex(version),
        "last_update": f"{year:04d}-{mm:02d}-{dd:02d}",
        "record_count": num_records,
        "header_length": header_len,
        "record_length": record_len,
        "fields": fields,
    }


def read_dbf_records(
    dbf_path: str | Path,
    encoding: str = "cp1256",
    use_snapshot_copy: bool = True,
    max_records: int | None = None,
) -> Tuple[Dict[str, Any], List[Dict[str, Any]]]:
    source = Path(dbf_path)
    if not source.exists():
        raise FileNotFoundError(f"الملف غير موجود: {source}")

    tmp_dir_obj = None
    target = source
    try:
        if use_snapshot_copy:
            tmp_dir_obj = tempfile.TemporaryDirectory(prefix="helper_dbf_snap_")
            target = Path(tmp_dir_obj.name) / source.name
            shutil.copy2(source, target)

        schema = read_dbf_schema(target, encoding=encoding)
        records: List[Dict[str, Any]] = []
        fields = schema["fields"]
        header_len = schema["header_length"]
        record_len = schema["record_length"]

        with open(target, "rb") as f:
            f.seek(header_len)
            for _ in range(schema["record_count"]):
                raw_rec = f.read(record_len)
                if len(raw_rec) < record_len:
                    break
                # Skip deleted FoxPro records ('*' = 0x2A)
                if raw_rec[0] == 0x2A:
                    continue
                offset = 1
                row: Dict[str, Any] = {}
                for field in fields:
                    flen = field["length"]
                    val = _parse_field_value(field["type"], raw_rec[offset : offset + flen], encoding)
                    row[field["name"]] = val
                    offset += flen
                records.append(row)
                if max_records is not None and len(records) >= max_records:
                    break

        return schema, records
    finally:
        if tmp_dir_obj is not None:
            tmp_dir_obj.cleanup()


def find_dbf_case_insensitive(folder: str | Path, filename: str) -> Path | None:
    target = filename.lower()
    folder_path = Path(folder)
    if not folder_path.exists():
        return None
    for entry in folder_path.iterdir():
        if entry.is_file() and entry.name.lower() == target:
            return entry
    return None
