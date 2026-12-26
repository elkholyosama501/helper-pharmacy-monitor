"""
Read-only Helper Visual FoxPro schema discovery tool.
Run this on the pharmacy PC against Helper's data folder (e.g. D:\\Helper\\Data).
It makes ZERO modifications to any file and generates schema_report.json so you
can accurately map Helper's DBF tables and Arabic columns.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any, Dict, List

from foxpro_reader import read_dbf_records


def scan_folder(data_dir: str | Path, encoding: str = "cp1256", sample_rows: int = 2) -> Dict[str, Any]:
    folder = Path(data_dir)
    if not folder.exists():
        raise FileNotFoundError(f"المجلد غير موجود: {folder}")

    dbf_files = sorted(
        [p for p in folder.iterdir() if p.is_file() and p.suffix.lower() == ".dbf"],
        key=lambda p: p.name.lower(),
    )

    tables: List[Dict[str, Any]] = []
    for dbf in dbf_files:
        try:
            schema, rows = read_dbf_records(dbf, encoding=encoding, use_snapshot_copy=True, max_records=sample_rows)
            tables.append(
                {
                    "file": dbf.name,
                    "size_kb": round(dbf.stat().st_size / 1024, 1),
                    "record_count": schema["record_count"],
                    "last_update": schema["last_update"],
                    "has_cdx_index": dbf.with_suffix(".cdx").exists() or dbf.with_suffix(".CDX").exists(),
                    "has_fpt_memo": dbf.with_suffix(".fpt").exists() or dbf.with_suffix(".FPT").exists(),
                    "fields": schema["fields"],
                    "sample_rows": rows,
                }
            )
        except Exception as exc:
            tables.append({"file": dbf.name, "error": str(exc)})

    return {
        "scanned_folder": str(folder),
        "encoding": encoding,
        "dbf_count": len(dbf_files),
        "tables": tables,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="فحص ملفات قاعدة بيانات FoxPro (DBF) الخاصة ببرنامج Helper (قراءة فقط)")
    parser.add_argument("data_dir", help="مسار مجلد بيانات برنامج Helper (مثلاً D:\\Helper\\Data)")
    parser.add_argument("--encoding", default="cp1256", help="ترميز اللغة العربية (افتراضياً cp1256)")
    parser.add_argument("--out", default="schema_report.json", help="اسم ملف التقرير الناتج")
    args = parser.parse_args()

    report = scan_folder(args.data_dir, encoding=args.encoding)
    out_path = Path(args.out)
    out_path.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"\nتم فحص {report['dbf_count']} ملف DBF بنجاح (قراءة فقط بدون أي تعديل).")
    print(f"تم حفظ التقرير في: {out_path.resolve()}\n")
    for t in report["tables"]:
        if "error" in t:
            print(f"  [!] {t['file']} -> خطأ: {t['error']}")
        else:
            idx = "CDX" if t["has_cdx_index"] else "no-idx"
            field_names = ", ".join(f["name"] for f in t["fields"][:8])
            more = f" (+{len(t['fields'])-8})" if len(t["fields"]) > 8 else ""
            print(f"  [OK] {t['file']:20s} | {t['record_count']:6d} صف | {idx:6s} | {field_names}{more}")


if __name__ == "__main__":
    main()
