@echo off
chcp 65001 > nul
echo ===================================================
echo   Helper Pharmacy Monitor - Windows Sync Agent
echo ===================================================
if not exist config.json (
  echo [تنبيه] لم يتم العثور على config.json
  echo قم بنسخ config.example.json إلى config.json وتعديل رابط السيرفر ومسار Helper أولاً.
  pause
  exit /b 1
)
python agent.py
pause
