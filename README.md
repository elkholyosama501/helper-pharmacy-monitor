# هلبر موبايل — تطبيق متابعة والتحكم في برنامج إدارة الصيدلية Helper (Visual FoxPro)

مشروع متكامل يربط **تطبيق أندرويد (Flutter APK)** ببرنامج إدارة الصيدلية **Helper** المبني على **Visual FoxPro (`.dbf` / `.cdx`)** عبر **وكيل مزامنة آمن على ويندوز** و **سيرفر وسيط (FastAPI + WebSocket)** للوصول من أي مكان عبر الإنترنت بأمان تام.

---

## مكونات المشروع

```text
helper_monitor/
├── mobile_app/      # تطبيق أندرويد Flutter (واجهة عربية RTL + وضع تجريبي مدمج)
├── backend/         # سيرفر FastAPI مركزي (JWT + صلاحيات + WebSocket + محرك تنبيهات + Docker)
└── foxpro_agent/    # وكيل ويندوز يقرأ ملفات FoxPro DBF ويكتب عبر VFPOLEDB.1 بأمان
```

---

## أهم مبدأ أمان مع قواعد بيانات Visual FoxPro (مهم جداً!)

> **تحذير تقني:** الكتابة المباشرة في ملفات `.dbf` باستخدام مكتبات عادية (مثل Python DBF writers) **لا تقوم بتحديث ملفات الفهرس `.cdx`**، مما قد يُتلف قاعدة بيانات برنامج Helper.

لذلك تم تصميم `foxpro_agent` بالطريقة الهندسية الآمنة:
1. **القراءة (Read-Only Snapshot):** يأخذ نسخة مؤقتة (snapshot) من ملف `.dbf` ويقرأها بترميز اللغة العربية **`cp1256`** مع تجاهل السجلات المحذوفة (`*`) — فلا يحدث أي تعليق أو File Lock لبرنامج Helper.
2. **الكتابة (Control Actions):** تتم **حصرياً على Windows عبر `VFPOLEDB.1`** مع:
   - إنشاء **نسخة احتياطية تلقائية** لملفات `.dbf` و `.cdx` و `.fpt` قبل كل تعديل.
   - وضع تجربة آمن افتراضياً (`dry_run_writes: true`) يطبع جملة الـ SQL المقترحة دون تعديل حقيقي حتى تتأكد من مطابقة أسماء الأعمدة.
   - إيقاف الكتابة افتراضياً (`enable_writes: false`) لحين مراجعة `table_mapping.json`.

---

## 1) تشغيل وتجربة تطبيق الأندرويد (APK) فوراً

يمكنك تثبيت ملف **`helper-mobile-release.apk`** على موبايلك الأندرويد مباشرة والضغط على:
> **"تجربة التطبيق الآن بدون سيرفر"**

ستعمل معك كل الشاشات ببيانات صيدلية مصرية واقعية (مبيعات، عجز درج، نواقص، صلاحية، مرتجعات معلقة، تعديل أسعار، صلاحيات موظفين، تسجيل سداد عملاء آجل، سجل أوامر المزامنة).

### حسابات الدخول الافتراضية (عند الربط بالسيرفر)
| الدور | اسم المستخدم | كلمة المرور | الصلاحيات |
|---|---|---|---|
| مالك الصيدلية | `owner` | `admin123` | متابعة + تحكم كامل + صلاحيات الموظفين |
| مدير الفرع | `manager` | `manager123` | متابعة + اعتماد مرتجعات + تعديل أسعار + سداد آجل |
| مراجع / مشاهد | `viewer` | `viewer123` | متابعة وتقارير فقط (بدون تعديل) |

> **غيّر كلمات المرور ومتغيرات البيئة `HELPER_JWT_SECRET` و `HELPER_AGENT_API_KEY` فوراً عند التشغيل الفعلي.**

---

## 2) تشغيل السيرفر الوسيط (FastAPI Backend)

### باستخدام Docker (الأسهل على أي VPS أو سيرفر)
```bash
cd backend
cp .env.example .env  # أو حدد المتغيرات مباشرة
HELPER_JWT_SECRET="strong-random-secret" HELPER_AGENT_API_KEY="strong-agent-key" docker compose up -d --build
```

### تشغيل محلي بدون Docker
```bash
cd backend
python -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### تشغيل الاختبارات الآلية
```bash
cd backend
PYTHONPATH=. .venv/bin/pytest -v tests/test_api.py
```

---

## 3) ربط برنامج Helper الحقيقي (خطوة بخطوة)

### الخطوة 1: فحص ملفات قاعدة بيانات Helper (قراءة فقط 100%)
على الكمبيوتر الرئيسي في الصيدلية:
1. انسخ مجلد `foxpro_agent/` إلى جهاز الصيدلية.
2. شغّل الملف **`scan_helper.bat`** واكتب مسار مجلد البيانات (مثلاً `D:\Helper\Data`).
3. سيخرج لك ملف **`schema_report.json`** فيه كل ملفات `.dbf` وعدد الصفوف وأسماء الأعمدة وعينة من البيانات العربية.
4. أرسل أو راجع هذا الملف وعدّل **`table_mapping.json`** (انسخه من `table_mapping.example.json`) لتطابق أسماء الجداول والأعمدة الفعلية في نسختك من Helper.

### الخطوة 2: تشغيل الوكيل في وضع القراءة والمراقبة
1. انسخ `config.example.json` إلى `config.json`.
2. ضع رابط السيرفر `server_url` والمفتاح `agent_api_key` ومسار Helper `helper_data_path`.
3. تأكد من تثبيت `requests`:
   ```cmd
   pip install -r requirements.txt
   ```
4. شغّل **`start_agent.bat`** — ستبدأ المبيعات، الدرج، المخزون، الصلاحية، والموردين بالوصول لتطبيقك لحظياً!

### الخطوة 3: تفعيل أوامر التحكم (الكتابة الآمنة على FoxPro)
راجع ملف **`foxpro_agent/install_windows_service.md`** لتثبيت **Microsoft Visual FoxPro OLE DB Provider (`VFPOLEDB.1`)** وتشغيل Python 32-bit + `pywin32` وتفعيل:
1. جرّب أولاً بـ `"enable_writes": true` و `"dry_run_writes": true`.
2. بعد التأكد من جمل `UPDATE ...` الصحيحة، بدّل `"dry_run_writes": false`.
