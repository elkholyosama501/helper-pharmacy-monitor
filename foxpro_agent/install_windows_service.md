# دليل تشغيل وكيل Helper كخدمة خلفية على Windows + الربط عبر الإنترنت

## أولاً: الوصول من أي مكان عبر الإنترنت (بدون فتح Ports في الراوتر!)

لا تقم أبداً بعمل Port Forwarding مباشر لمجلد FoxPro أو راوتر الصيدلية. بدلاً من ذلك لديك خياران آمنان:

1. **الخيار الموصى به (VPS + HTTPS):**
   - ارفع مجلد `backend/` على VPS صغير (أو Railway / Render / Fly.io).
   - اجعل وكيل الصيدلية `foxpro_agent` يتصل **للخارج فقط (Outbound HTTPS)** بالسيرفر.
   - تطبيق الموبايل يتصل بنفس السيرفر من أي شبكة (4G / Wi-Fi).
2. **الخيار المجاني (Cloudflare Tunnel / Tailscale):**
   - إذا أردت تشغيل `backend/` على نفس كمبيوتر الصيدلية، استخدم `cloudflared tunnel` أو `Tailscale` لمنحك رابط `https://...` خاص ومشفّر.

---

## ثانياً: تفعيل الكتابة الآمنة عبر `VFPOLEDB.1`

لأن **Microsoft Visual FoxPro OLE DB Provider (`VFPOLEDB.1`)** متاح بنسخة **32-bit فقط**:
1. ثبّت **Python 32-bit** على جهاز الصيدلية (إذا كنت تريد الكتابة المباشرة لـ FoxPro؛ أما القراءة فقط فتعمل على 64-bit أو 32-bit).
2. ثبّت **Microsoft Visual FoxPro OLE DB Provider 9.0** (`vfpoledbsetup.msi`).
3. ثبّت الحزم:
   ```cmd
   pip install requests pywin32
   ```
4. شغّل `scan_helper.bat` وتأكد من أسماء الجداول والأعمدة في `table_mapping.json`.
5. فعّل أولاً في `config.json`:
   ```json
   "enable_writes": true,
   "dry_run_writes": true
   ```
   راقب الرسائل التي تصل إلى تبويب **"الأوامر"** في تطبيق الأندرويد للتأكد من صحة الـ SQL.
6. عند التأكد الكامل، غيّر `"dry_run_writes": false`، وستُحفظ نسخة احتياطية تلقائية في مجلد `backups/` قبل أي تعديل.

---

## ثالثاً: التشغيل التلقائي مع بداية تشغيل ويندوز

يمكنك استخدام **Task Scheduler** في Windows:
- **Trigger:** At startup (عند تشغيل الجهاز)
- **Action:** `pythonw.exe` (ليعمل في الخلفية بدون شاشة سوداء)
- **Arguments:** `C:\helper_monitor\foxpro_agent\agent.py`
- **Start in:** `C:\helper_monitor\foxpro_agent`
- أو استخدم أداة **NSSM** لتثبيته كـ Windows Service رسمية تعيد التشغيل تلقائياً عند أي انقطاع.
