@echo off
chcp 65001 > nul
echo ===================================================
echo   Helper Pharmacy Monitor - Schema Scanner (قراءة فقط)
echo ===================================================
set /p HELPER_DIR="اكتب مسار مجلد بيانات برنامج Helper (مثال D:\Helper\Data): "
python scan_foxpro_schema.py "%HELPER_DIR%" --out schema_report.json
echo.
pause
