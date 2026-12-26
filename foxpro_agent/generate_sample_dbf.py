"""
Generates real binary Visual FoxPro-compatible .dbf files (Windows-1256 Arabic)
so the FoxPro reader, schema scanner, and sync agent can be tested end-to-end
without needing a live Helper installation.
"""

from __future__ import annotations

import datetime
import struct
from pathlib import Path
from typing import Any, List, Tuple


def write_dbf(
    path: str | Path,
    fields: List[Tuple[str, str, int, int]],
    rows: List[dict],
    encoding: str = "cp1256",
) -> None:
    target = Path(path)
    target.parent.mkdir(parents=True, exist_ok=True)
    today = datetime.date.today()

    header_len = 32 + 32 * len(fields) + 1
    record_len = 1 + sum(f[2] for f in fields)

    header = struct.pack(
        "<BBBBIHH",
        0x30,  # Visual FoxPro DBF
        today.year - 2000,
        today.month,
        today.day,
        len(rows),
        header_len,
        record_len,
    ) + b"\x00" * 20

    field_descs = bytearray()
    for name, ftype, flen, fdec in fields:
        name_bytes = name.encode("ascii")[:11].ljust(11, b"\x00")
        desc = name_bytes + ftype.encode("ascii") + b"\x00" * 4 + bytes([flen, fdec]) + b"\x00" * 14
        field_descs.extend(desc)
    field_descs.append(0x0D)  # Header terminator

    body = bytearray()
    for row in rows:
        body.append(0x20)  # Active (non-deleted) record
        for name, ftype, flen, fdec in fields:
            val: Any = row.get(name, "")
            if ftype == "C":
                enc = str(val).encode(encoding, errors="replace")[:flen].ljust(flen, b" ")
                body.extend(enc)
            elif ftype == "N":
                if fdec > 0:
                    s = f"{float(val):{flen}.{fdec}f}"
                else:
                    s = f"{int(val):{flen}d}"
                body.extend(s.encode("ascii")[:flen].rjust(flen, b" "))
            elif ftype == "L":
                body.extend(b"T" if val else b"F")
            elif ftype == "D":
                s = str(val).replace("-", "")[:8].ljust(8, " ")
                body.extend(s.encode("ascii"))
    body.append(0x1A)  # EOF marker

    with open(target, "wb") as f:
        f.write(header)
        f.write(field_descs)
        f.write(body)


def generate_demo_helper_folder(out_dir: str | Path) -> Path:
    folder = Path(out_dir)
    folder.mkdir(parents=True, exist_ok=True)

    write_dbf(
        folder / "ITEMS.DBF",
        [
            ("ITEM_CODE", "C", 12, 0),
            ("BARCODE", "C", 16, 0),
            ("ITEM_NAME", "C", 40, 0),
            ("SALE_PRICE", "N", 10, 2),
            ("COST_PRICE", "N", 10, 2),
            ("DISC_PCT", "N", 6, 2),
            ("QTY", "N", 8, 0),
            ("MIN_QTY", "N", 8, 0),
            ("BATCH_NO", "C", 12, 0),
            ("EXP_DATE", "D", 8, 0),
        ],
        [
            {
                "ITEM_CODE": "ITM-F001",
                "BARCODE": "6221009988011",
                "ITEM_NAME": "أموكسيل 500 مجم كبسول",
                "SALE_PRICE": 64.00,
                "COST_PRICE": 49.50,
                "DISC_PCT": 0.0,
                "QTY": 4,
                "MIN_QTY": 12,
                "BATCH_NO": "AX991",
                "EXP_DATE": "20270210",
            },
            {
                "ITEM_CODE": "ITM-F002",
                "BARCODE": "6221009988022",
                "ITEM_NAME": "بروفين 400 مجم أقراص",
                "SALE_PRICE": 42.00,
                "COST_PRICE": 31.00,
                "DISC_PCT": 5.0,
                "QTY": 35,
                "MIN_QTY": 10,
                "BATCH_NO": "BR442",
                "EXP_DATE": "20280501",
            },
        ],
    )

    write_dbf(
        folder / "SALES.DBF",
        [
            ("INV_NO", "C", 14, 0),
            ("INV_TYPE", "C", 10, 0),
            ("PAY_TYPE", "C", 10, 0),
            ("USER_NAME", "C", 25, 0),
            ("CUST_NAME", "C", 25, 0),
            ("NET_AMT", "N", 10, 2),
            ("DISC_PCT", "N", 6, 2),
            ("INV_DATE", "D", 8, 0),
        ],
        [
            {
                "INV_NO": "INV-F9901",
                "INV_TYPE": "sale",
                "PAY_TYPE": "cash",
                "USER_NAME": "د. كريم مصطفى",
                "CUST_NAME": "عميل نقدي",
                "NET_AMT": 325.00,
                "DISC_PCT": 5.0,
                "INV_DATE": "20261225",
            },
            {
                "INV_NO": "INV-F9902",
                "INV_TYPE": "void",
                "PAY_TYPE": "cash",
                "USER_NAME": "محمود سعيد",
                "CUST_NAME": "عميل نقدي",
                "NET_AMT": 190.00,
                "DISC_PCT": 0.0,
                "INV_DATE": "20261225",
            },
        ],
    )

    write_dbf(
        folder / "USERS.DBF",
        [
            ("USER_CODE", "C", 10, 0),
            ("USER_NAME", "C", 25, 0),
            ("JOB_TITLE", "C", 25, 0),
            ("IS_ACTIVE", "L", 1, 0),
            ("CAN_DISC", "L", 1, 0),
            ("MAX_DISC", "N", 6, 2),
        ],
        [
            {
                "USER_CODE": "EMP01",
                "USER_NAME": "د. كريم مصطفى",
                "JOB_TITLE": "صيدلي أول",
                "IS_ACTIVE": True,
                "CAN_DISC": True,
                "MAX_DISC": 15.0,
            }
        ],
    )
    return folder


if __name__ == "__main__":
    out = generate_demo_helper_folder(Path(__file__).parent / "sample_helper_data")
    print(f"Created sample Visual FoxPro DBF files in: {out}")
