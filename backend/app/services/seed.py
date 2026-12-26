from datetime import date, datetime, timedelta

from ..auth import hash_password
from ..database import db_session, log_audit


def seed_if_empty() -> None:
    with db_session() as conn:
        user_count = conn.execute("SELECT COUNT(*) AS c FROM users").fetchone()["c"]
        if user_count > 0:
            return

        # Default accounts (documented clearly in README for first login)
        users = [
            ("owner", "د. أحمد المنشاوي (صاحب الصيدلية)", hash_password("admin123"), "owner"),
            ("manager", "د. سارة عبد الرحمن (مديرة الفرع)", hash_password("manager123"), "manager"),
            ("viewer", "أ. محمد حسن (مراجع حسابات)", hash_password("viewer123"), "viewer"),
        ]
        conn.executemany(
            "INSERT INTO users (username, full_name, password_hash, role) VALUES (?, ?, ?, ?)",
            users,
        )

        # Pharmacy employees linked to Helper user codes
        employees = [
            ("EMP01", "د. كريم مصطفى", "صيدلي أول - شفت صباحي", "01012345678", 1, 1, 15.0, 0, 1, 0),
            ("EMP02", "د. ندى إبراهيم", "صيدلي - شفت مسائي", "01123456789", 1, 1, 10.0, 0, 0, 0),
            ("EMP03", "محمود سعيد", "كاشير ومبيعات", "01234567890", 1, 1, 5.0, 0, 0, 0),
            ("EMP04", "يوسف عادل", "مسؤول مخزون ومشتريات", "01545678901", 1, 0, 0.0, 0, 0, 1),
            ("EMP05", "عمرو فتحي", "كاشير (متدرب)", "01099887766", 0, 0, 0.0, 0, 0, 0),
        ]
        conn.executemany(
            """
            INSERT INTO employees
                (helper_emp_code, name, role_title, phone, is_active, can_apply_discount, max_discount_pct, can_void_invoice, can_process_return, can_edit_price)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            employees,
        )

        now = datetime.now()
        today = date.today()

        # Shifts
        shifts = [
            (
                "SH-2026-1225-A",
                "د. كريم مصطفى",
                "EMP01",
                (now.replace(hour=8, minute=0, second=0)).strftime("%Y-%m-%d %H:%M:%S"),
                (now.replace(hour=16, minute=0, second=0)).strftime("%Y-%m-%d %H:%M:%S"),
                "closed",
                1500.0,
                16840.0,
                16715.0,
                -125.0,
                15340.0,
                6420.0,
                1280.0,
                450.0,
                84,
            ),
            (
                "SH-2026-1225-B",
                "د. ندى إبراهيم",
                "EMP02",
                (now.replace(hour=16, minute=0, second=0)).strftime("%Y-%m-%d %H:%M:%S"),
                None,
                "open",
                2000.0,
                12960.0,
                None,
                None,
                10960.0,
                5120.0,
                840.0,
                210.0,
                62,
            ),
        ]
        conn.executemany(
            """
            INSERT INTO shifts
                (helper_shift_code, cashier_name, cashier_code, opened_at, closed_at, status,
                 opening_cash, expected_cash, actual_cash, variance, cash_sales, card_sales,
                 credit_sales, returns_total, invoices_count)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            shifts,
        )

        # Inventory items (Egyptian market names, realistic EGP prices, expiry & shortage states)
        inventory = [
            ("ITM-1001", "6221001001011", "بانادول إكسترا 24 قرص", "Panadol Extra 24 Tab", "مسكنات", "GSK", "علبة", 29.0, 38.0, 0, 86, 20, "BX2409", (today + timedelta(days=340)).isoformat()),
            ("ITM-1002", "6221001001028", "أوجمنتين 1 جم 14 قرص", "Augmentin 1g 14 Tab", "مضادات حيوية", "GSK", "علبة", 142.0, 178.0, 0, 6, 15, "AG8812", (today + timedelta(days=210)).isoformat()),
            ("ITM-1003", "6221001001035", "كونكور 5 مجم 30 قرص", "Concor 5mg 30 Tab", "قلب وضغط", "Merck", "علبة", 56.0, 72.0, 0, 42, 15, "CC5019", (today + timedelta(days=22)).isoformat()),
            ("ITM-1004", "6221001001042", "جلوكوفاج 1000 مجم 30 قرص", "Glucophage 1000mg 30 Tab", "سكر", "Merck", "علبة", 62.0, 81.0, 0, 3, 12, "GL1120", (today + timedelta(days=180)).isoformat()),
            ("ITM-1005", "6221001001059", "أوميبرازول 20 مجم 14 كبسولة", "Omeprazole 20mg 14 Cap", "معدة", "EIPICO", "علبة", 34.0, 46.0, 5, 19, 10, "OM3304", (today + timedelta(days=52)).isoformat()),
            ("ITM-1006", "6221001001066", "كاتافلام 50 مجم 20 قرص", "Cataflam 50mg 20 Tab", "مسكنات", "Novartis", "علبة", 52.0, 68.0, 0, 0, 15, "CT7741", (today + timedelta(days=400)).isoformat()),
            ("ITM-1007", "6221001001073", "زيرتك 10 مجم 20 قرص", "Zyrtec 10mg 20 Tab", "حساسية", "UCB", "علبة", 68.0, 89.0, 0, 28, 10, "ZY9921", (today + timedelta(days=15)).isoformat()),
            ("ITM-1008", "6221001001080", "فيتامين د3 5000 وحدة", "Vitamin D3 5000 IU", "فيتامينات", "Eva Pharma", "علبة", 110.0, 145.0, 10, 54, 15, "VD6102", (today + timedelta(days=290)).isoformat()),
            ("ITM-1009", "6221001001097", "لاروش بوزيه أنثيليوس SPF50", "La Roche-Posay Anthelios", "مستحضرات تجميل", "La Roche", "عبوة", 590.0, 760.0, 5, 9, 5, "LR4410", (today + timedelta(days=74)).isoformat()),
            ("ITM-1010", "6221001001103", "أنسولين لانتوس سولوستار قلم", "Lantus SoloStar Pen", "سكر", "Sanofi", "قلم", 240.0, 295.0, 0, 4, 10, "LN2050", (today + timedelta(days=38)).isoformat()),
            ("ITM-1011", "6221001001110", "أوتريفين للكبار نقط أنف", "Otrivin Adult Drops", "أنف وأذن", "Haleon", "زجاجة", 19.5, 27.0, 0, 63, 20, "OT1983", (today - timedelta(days=4)).isoformat()),
            ("ITM-1012", "6221001001127", "كريم ميبو 30 جم للحروق", "Mebo Cream 30g", "جلدية", "Julphar", "أنبوب", 78.0, 102.0, 0, 14, 10, "MB5531", (today + timedelta(days=410)).isoformat()),
        ]
        conn.executemany(
            """
            INSERT INTO inventory_items
                (helper_item_code, barcode, name_ar, name_en, category, manufacturer, unit,
                 cost_price, sale_price, discount_pct, stock_qty, reorder_level, batch_no, expiry_date)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            inventory,
        )

        # Sales & return & void invoices
        inv_rows = [
            ("INV-90481", "sale", "cash", "د. ندى إبراهيم", "عميل نقدي", "SH-2026-1225-B", 4, 520.0, 26.0, 5.0, 494.0, 112.0, "auto_approved", "", (now - timedelta(minutes=12)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90480", "sale", "card", "د. ندى إبراهيم", "أ. طارق محمود", "SH-2026-1225-B", 2, 938.0, 206.36, 22.0, 731.64, 65.0, "auto_approved", "خصم خاص للعميل", (now - timedelta(minutes=34)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90479", "return", "cash", "محمود سعيد", "منى عبد الله", "SH-2026-1225-B", 1, 295.0, 0.0, 0.0, 295.0, -55.0, "pending", "طلب مرتجع قلم أنسولين - يحتاج اعتماد المالك", (now - timedelta(minutes=48)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90478", "void", "cash", "د. كريم مصطفى", "عميل نقدي", "SH-2026-1225-A", 3, 418.0, 0.0, 0.0, 418.0, 0.0, "auto_approved", "إلغاء فاتورة بعد الطباعة بسبب خطأ في الباركود", (now - timedelta(hours=2, minutes=15)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90477", "sale", "credit", "د. كريم مصطفى", "شركة النور للتأمين", "SH-2026-1225-A", 6, 1280.0, 64.0, 5.0, 1216.0, 285.0, "auto_approved", "روشتة تعاقد شهرية", (now - timedelta(hours=3, minutes=5)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90476", "sale", "cash", "د. كريم مصطفى", "عميل نقدي", "SH-2026-1225-A", 3, 315.0, 0.0, 0.0, 315.0, 74.0, "auto_approved", "", (now - timedelta(hours=4, minutes=20)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90475", "return", "cash", "د. ندى إبراهيم", "خالد سمير", "SH-2026-1225-B", 2, 178.0, 0.0, 0.0, 178.0, -36.0, "pending", "تغيير الصنف من قبل الطبيب", (now - timedelta(hours=5, minutes=10)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90474", "sale", "card", "د. كريم مصطفى", "عميل نقدي", "SH-2026-1225-A", 5, 1840.0, 92.0, 5.0, 1748.0, 392.0, "auto_approved", "", (now - timedelta(hours=6, minutes=30)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90473", "sale", "cash", "د. كريم مصطفى", "عميل نقدي", "SH-2026-1225-A", 4, 860.0, 17.2, 2.0, 842.8, 198.0, "auto_approved", "", (now - timedelta(hours=7, minutes=45)).strftime("%Y-%m-%d %H:%M:%S")),
            ("INV-90472", "sale", "mixed", "د. كريم مصطفى", "حسام الدين علي", "SH-2026-1225-A", 7, 2450.0, 122.5, 5.0, 2327.5, 512.0, "auto_approved", "", (now - timedelta(hours=9)).strftime("%Y-%m-%d %H:%M:%S")),
        ]
        for row in inv_rows:
            cur = conn.execute(
                """
                INSERT INTO invoices
                    (helper_inv_no, invoice_type, payment_method, cashier_name, customer_name,
                     shift_code, items_count, subtotal, discount_amount, discount_pct,
                     net_total, estimated_profit, approval_status, notes, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                row,
            )
            inv_id = cur.lastrowid
            if row[0] == "INV-90481":
                conn.executemany(
                    "INSERT INTO invoice_items (invoice_id, item_code, item_name, quantity, unit_price, discount_pct, line_total) VALUES (?, ?, ?, ?, ?, ?, ?)",
                    [
                        (inv_id, "ITM-1001", "بانادول إكسترا 24 قرص", 2, 38.0, 0, 76.0),
                        (inv_id, "ITM-1008", "فيتامين د3 5000 وحدة", 2, 145.0, 10, 261.0),
                        (inv_id, "ITM-1012", "كريم ميبو 30 جم للحروق", 1, 102.0, 0, 102.0),
                        (inv_id, "ITM-1003", "كونكور 5 مجم 30 قرص", 1, 72.0, 0, 72.0),
                    ],
                )
            elif row[0] == "INV-90480":
                conn.executemany(
                    "INSERT INTO invoice_items (invoice_id, item_code, item_name, quantity, unit_price, discount_pct, line_total) VALUES (?, ?, ?, ?, ?, ?, ?)",
                    [
                        (inv_id, "ITM-1009", "لاروش بوزيه أنثيليوس SPF50", 1, 760.0, 22, 592.8),
                        (inv_id, "ITM-1002", "أوجمنتين 1 جم 14 قرص", 1, 178.0, 22, 138.84),
                    ],
                )
            elif row[0] == "INV-90479":
                conn.execute(
                    "INSERT INTO invoice_items (invoice_id, item_code, item_name, quantity, unit_price, discount_pct, line_total) VALUES (?, ?, ?, ?, ?, ?, ?)",
                    (inv_id, "ITM-1010", "أنسولين لانتوس سولوستار قلم", 1, 295.0, 0, 295.0),
                )

        # Suppliers
        suppliers = [
            ("SUP-01", "المتحدة للصيادلة", "0224567890", 48250.0, 142000.0, (today - timedelta(days=2)).isoformat(), "30 يوم"),
            ("SUP-02", "ابن سينا فارما", "0226789012", 31400.0, 98500.0, (today - timedelta(days=1)).isoformat(), "45 يوم"),
            ("SUP-03", "فارما أوفر سيز", "0229876543", 19800.0, 64200.0, (today - timedelta(days=4)).isoformat(), "30 يوم"),
            ("SUP-04", "مخزن الشفاء لتوزيع الأدوية", "01001122334", 8650.0, 29400.0, (today - timedelta(days=6)).isoformat(), "15 يوم"),
        ]
        conn.executemany(
            """
            INSERT INTO suppliers
                (helper_sup_code, name, phone, balance_due, total_purchases_month, last_invoice_date, payment_terms)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            suppliers,
        )

        # Purchase invoices
        purchases = [
            ("PUR-4410", "ابن سينا فارما", "SUP-02", (today - timedelta(days=1)).isoformat(), 24, 18650.0, 10000.0, "partial", (today + timedelta(days=44)).isoformat(), "طلبية مضادات حيوية وأدوية سكر"),
            ("PUR-4409", "المتحدة للصيادلة", "SUP-01", (today - timedelta(days=2)).isoformat(), 38, 32400.0, 0.0, "unpaid", (today + timedelta(days=28)).isoformat(), "فاتورة شهرية - تحتاج مراجعة الخصم"),
            ("PUR-4408", "فارما أوفر سيز", "SUP-03", (today - timedelta(days=4)).isoformat(), 19, 14900.0, 14900.0, "posted", (today + timedelta(days=26)).isoformat(), "مسددة بالكامل"),
            ("PUR-4407", "مخزن الشفاء لتوزيع الأدوية", "SUP-04", (today - timedelta(days=6)).isoformat(), 11, 8650.0, 0.0, "pending_review", (today + timedelta(days=9)).isoformat(), "توجد بونص إضافي قيد التأكيد"),
        ]
        conn.executemany(
            """
            INSERT INTO purchase_invoices
                (helper_pur_no, supplier_name, supplier_code, invoice_date, items_count, total_amount, paid_amount, status, due_date, notes)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            purchases,
        )

        # Customers (Credit / الآجل)
        customers = [
            ("CUST-01", "شركة النور للتأمين الطبي", "0223344556", 14850.0, 20000.0, (today - timedelta(days=12)).isoformat(), today.isoformat(), 0),
            ("CUST-02", "أ. محمد عبد الفتاح (آجل شهري)", "01055667788", 2850.0, 2500.0, (today - timedelta(days=48)).isoformat(), (today - timedelta(days=3)).isoformat(), 1),
            ("CUST-03", "م. هالة السعيد", "01199887766", 1120.0, 3000.0, (today - timedelta(days=10)).isoformat(), (today - timedelta(days=2)).isoformat(), 0),
            ("CUST-04", "د. عماد شكري (عيادة الأسنان)", "01244556677", 4390.0, 4000.0, (today - timedelta(days=39)).isoformat(), (today - timedelta(days=1)).isoformat(), 1),
            ("CUST-05", "مدام صفاء المنياوي", "01566778899", 640.0, 1500.0, (today - timedelta(days=5)).isoformat(), (today - timedelta(days=5)).isoformat(), 0),
        ]
        conn.executemany(
            """
            INSERT INTO customers
                (helper_cust_code, name, phone, credit_balance, credit_limit, last_payment_date, last_purchase_date, is_overdue)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            customers,
        )

        # Alerts
        alerts = [
            ("void_invoice", "critical", "فاتورة ملغاة #INV-90478", "تم إلغاء فاتورة بقيمة 418.00 ج.م بواسطة د. كريم مصطفى بعد الطباعة.", "invoice", "INV-90478", 0, "void:INV-90478"),
            ("drawer_variance", "critical", "عجز في الدرج (125.00 ج.م)", "وردية د. كريم مصطفى (SH-2026-1225-A) أُغلقت بعجز نقدي 125.00 ج.م.", "shift", "SH-2026-1225-A", 0, "var:SH-2026-1225-A"),
            ("high_discount", "warning", "خصم مرتفع (22.0%)", "فاتورة #INV-90480 تحتوي على خصم 22% (الحد المسموح 15%) بواسطة د. ندى إبراهيم.", "invoice", "INV-90480", 0, "disc:INV-90480"),
            ("expiry", "critical", "صنف منتهي الصلاحية: أوتريفين للكبار", "تشغيلة OT1983 انتهت صلاحيتها منذ 4 أيام (متبقي 63 زجاجة).", "item", "ITM-1011", 0, "exp:ITM-1011"),
            ("low_stock", "critical", "نفد من المخزون: كاتافلام 50 مجم", "رصيد كاتافلام 50 مجم وصل إلى 0 علبة — يرجى إضافته للطلبية.", "item", "ITM-1006", 0, "low:ITM-1006"),
            ("return_pending", "warning", "مرتجع ينتظر الاعتماد #INV-90479", "طلب مرتجع أنسولين لانتوس بقيمة 295.00 ج.م من محمود سعيد.", "invoice", "INV-90479", 0, "ret:INV-90479"),
            ("expiry", "warning", "قرب انتهاء صلاحية (15 يوم)", "زيرتك 10 مجم — تشغيلة ZY9921 تنتهي خلال 15 يوماً (كمية: 28).", "item", "ITM-1007", 1, "exp:ITM-1007"),
        ]
        conn.executemany(
            """
            INSERT INTO alerts (alert_type, severity, title, message, entity_type, entity_id, is_read, dedup_key)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            alerts,
        )

        # Sample control commands history
        conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message, executed_at)
            VALUES ('update_price', 'ITM-1008', '{"name_ar":"فيتامين د3 5000 وحدة","old_price":138.0,"sale_price":145.0}', 'executed', 'د. أحمد المنشاوي', 'تم التحديث في وضع المحاكاة بنجاح', datetime('now', '-2 hours'))
            """
        )
        conn.execute(
            """
            INSERT INTO commands (command_type, target_code, payload_json, status, requested_by, agent_message)
            VALUES ('toggle_employee_status', 'EMP05', '{"name":"عمرو فتحي","is_active":false}', 'pending', 'د. أحمد المنشاوي', 'في انتظار استلام وكيل Helper على جهاز الصيدلية')
            """
        )

        log_audit(conn, "النظام", "تهيئة البيانات", "Helper Monitor", "تم تحميل بيانات تجريبية واقعية لصيدلية مصرية")
