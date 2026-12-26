import '../models/models.dart';

/// Built-in realistic Egyptian pharmacy dataset so the APK works seamlessly
/// right after installation, even before connecting a cloud server or Helper PC.
class DemoStore {
  int _nextCmdId = 200;
  int _nextAuditId = 200;

  Map<String, dynamic> settings = {
    'pharmacy_name': 'صيدلية الأمل الحديثة',
    'branch_name': 'الفرع الرئيسي - مدينة نصر',
    'currency': 'ج.م',
    'max_discount_pct': 15.0,
    'drawer_variance_limit': 50.0,
    'expiry_warning_days': 90,
    'low_stock_threshold': 10,
    'notify_voided_invoice': true,
    'notify_high_discount': true,
    'notify_drawer_variance': true,
    'notify_expiry': true,
    'notify_low_stock': true,
  };

  List<InvoiceModel> invoices = [
    InvoiceModel(
      invNo: 'INV-90481',
      invoiceType: 'sale',
      paymentMethod: 'cash',
      cashierName: 'د. ندى إبراهيم',
      customerName: 'عميل نقدي',
      shiftCode: 'SH-1225-B',
      itemsCount: 4,
      subtotal: 520,
      discountAmount: 26,
      discountPct: 5,
      netTotal: 494,
      estimatedProfit: 112,
      approvalStatus: 'auto_approved',
      notes: '',
      createdAt: '2026-12-25 18:45',
      items: const [
        InvoiceItemLine(itemCode: 'ITM-1001', itemName: 'بانادول إكسترا 24 قرص', quantity: 2, unitPrice: 38, discountPct: 0, lineTotal: 76),
        InvoiceItemLine(itemCode: 'ITM-1008', itemName: 'فيتامين د3 5000 وحدة', quantity: 2, unitPrice: 145, discountPct: 10, lineTotal: 261),
        InvoiceItemLine(itemCode: 'ITM-1012', itemName: 'كريم ميبو 30 جم', quantity: 1, unitPrice: 102, discountPct: 0, lineTotal: 102),
      ],
    ),
    InvoiceModel(
      invNo: 'INV-90480',
      invoiceType: 'sale',
      paymentMethod: 'card',
      cashierName: 'د. ندى إبراهيم',
      customerName: 'أ. طارق محمود',
      shiftCode: 'SH-1225-B',
      itemsCount: 2,
      subtotal: 938,
      discountAmount: 206.36,
      discountPct: 22,
      netTotal: 731.64,
      estimatedProfit: 65,
      approvalStatus: 'auto_approved',
      notes: 'خصم مرتفع يتجاوز الحد المسموح (15%)',
      createdAt: '2026-12-25 18:10',
      items: const [
        InvoiceItemLine(itemCode: 'ITM-1009', itemName: 'لاروش بوزيه أنثيليوس SPF50', quantity: 1, unitPrice: 760, discountPct: 22, lineTotal: 592.8),
        InvoiceItemLine(itemCode: 'ITM-1002', itemName: 'أوجمنتين 1 جم 14 قرص', quantity: 1, unitPrice: 178, discountPct: 22, lineTotal: 138.84),
      ],
    ),
    InvoiceModel(
      invNo: 'INV-90479',
      invoiceType: 'return',
      paymentMethod: 'cash',
      cashierName: 'محمود سعيد',
      customerName: 'منى عبد الله',
      shiftCode: 'SH-1225-B',
      itemsCount: 1,
      subtotal: 295,
      discountAmount: 0,
      discountPct: 0,
      netTotal: 295,
      estimatedProfit: -55,
      approvalStatus: 'pending',
      notes: 'مرتجع قلم أنسولين لانتوس — يحتاج اعتماد المالك',
      createdAt: '2026-12-25 17:42',
      items: const [
        InvoiceItemLine(itemCode: 'ITM-1010', itemName: 'أنسولين لانتوس سولوستار قلم', quantity: 1, unitPrice: 295, discountPct: 0, lineTotal: 295),
      ],
    ),
    InvoiceModel(
      invNo: 'INV-90478',
      invoiceType: 'void',
      paymentMethod: 'cash',
      cashierName: 'د. كريم مصطفى',
      customerName: 'عميل نقدي',
      shiftCode: 'SH-1225-A',
      itemsCount: 3,
      subtotal: 418,
      discountAmount: 0,
      discountPct: 0,
      netTotal: 418,
      estimatedProfit: 0,
      approvalStatus: 'auto_approved',
      notes: 'إلغاء فاتورة بعد الطباعة بسبب خطأ في الباركود',
      createdAt: '2026-12-25 15:20',
    ),
    InvoiceModel(
      invNo: 'INV-90477',
      invoiceType: 'sale',
      paymentMethod: 'credit',
      cashierName: 'د. كريم مصطفى',
      customerName: 'شركة النور للتأمين الطبي',
      shiftCode: 'SH-1225-A',
      itemsCount: 6,
      subtotal: 1280,
      discountAmount: 64,
      discountPct: 5,
      netTotal: 1216,
      estimatedProfit: 285,
      approvalStatus: 'auto_approved',
      notes: 'روشتة تعاقد شهرية',
      createdAt: '2026-12-25 14:05',
    ),
    InvoiceModel(
      invNo: 'INV-90475',
      invoiceType: 'return',
      paymentMethod: 'cash',
      cashierName: 'د. ندى إبراهيم',
      customerName: 'خالد سمير',
      shiftCode: 'SH-1225-B',
      itemsCount: 2,
      subtotal: 178,
      discountAmount: 0,
      discountPct: 0,
      netTotal: 178,
      estimatedProfit: -36,
      approvalStatus: 'pending',
      notes: 'تغيير الصنف من قبل الطبيب',
      createdAt: '2026-12-25 12:30',
    ),
    InvoiceModel(
      invNo: 'INV-90474',
      invoiceType: 'sale',
      paymentMethod: 'card',
      cashierName: 'د. كريم مصطفى',
      customerName: 'عميل نقدي',
      shiftCode: 'SH-1225-A',
      itemsCount: 5,
      subtotal: 1840,
      discountAmount: 92,
      discountPct: 5,
      netTotal: 1748,
      estimatedProfit: 392,
      approvalStatus: 'auto_approved',
      notes: '',
      createdAt: '2026-12-25 11:15',
    ),
    InvoiceModel(
      invNo: 'INV-90472',
      invoiceType: 'sale',
      paymentMethod: 'mixed',
      cashierName: 'د. كريم مصطفى',
      customerName: 'حسام الدين علي',
      shiftCode: 'SH-1225-A',
      itemsCount: 7,
      subtotal: 2450,
      discountAmount: 122.5,
      discountPct: 5,
      netTotal: 2327.5,
      estimatedProfit: 512,
      approvalStatus: 'auto_approved',
      notes: '',
      createdAt: '2026-12-25 09:40',
    ),
  ];

  List<ShiftModel> shifts = const [
    ShiftModel(
      shiftCode: 'SH-1225-B',
      cashierName: 'د. ندى إبراهيم',
      openedAt: '2026-12-25 16:00',
      status: 'open',
      openingCash: 2000,
      expectedCash: 12960,
      cashSales: 10960,
      cardSales: 5120,
      creditSales: 840,
      returnsTotal: 210,
      invoicesCount: 62,
    ),
    ShiftModel(
      shiftCode: 'SH-1225-A',
      cashierName: 'د. كريم مصطفى',
      openedAt: '2026-12-25 08:00',
      closedAt: '2026-12-25 16:00',
      status: 'closed',
      openingCash: 1500,
      expectedCash: 16840,
      actualCash: 16715,
      variance: -125,
      cashSales: 15340,
      cardSales: 6420,
      creditSales: 1280,
      returnsTotal: 450,
      invoicesCount: 84,
    ),
  ];

  List<InventoryItem> inventory = [
    InventoryItem(itemCode: 'ITM-1001', barcode: '6221001001011', nameAr: 'بانادول إكسترا 24 قرص', nameEn: 'Panadol Extra', category: 'مسكنات', unit: 'علبة', costPrice: 29, salePrice: 38, discountPct: 0, stockQty: 86, reorderLevel: 20, batchNo: 'BX2409', expiryDate: '2027-11-30', daysToExpiry: 340, expiryStatus: 'ok', isShortage: false),
    InventoryItem(itemCode: 'ITM-1002', barcode: '6221001001028', nameAr: 'أوجمنتين 1 جم 14 قرص', nameEn: 'Augmentin 1g', category: 'مضادات حيوية', unit: 'علبة', costPrice: 142, salePrice: 178, discountPct: 0, stockQty: 6, reorderLevel: 15, batchNo: 'AG8812', expiryDate: '2027-07-23', daysToExpiry: 210, expiryStatus: 'ok', isShortage: true),
    InventoryItem(itemCode: 'ITM-1003', barcode: '6221001001035', nameAr: 'كونكور 5 مجم 30 قرص', nameEn: 'Concor 5mg', category: 'قلب وضغط', unit: 'علبة', costPrice: 56, salePrice: 72, discountPct: 0, stockQty: 42, reorderLevel: 15, batchNo: 'CC5019', expiryDate: '2027-01-16', daysToExpiry: 22, expiryStatus: 'critical', isShortage: false),
    InventoryItem(itemCode: 'ITM-1004', barcode: '6221001001042', nameAr: 'جلوكوفاج 1000 مجم 30 قرص', nameEn: 'Glucophage 1000mg', category: 'سكر', unit: 'علبة', costPrice: 62, salePrice: 81, discountPct: 0, stockQty: 3, reorderLevel: 12, batchNo: 'GL1120', expiryDate: '2027-06-23', daysToExpiry: 180, expiryStatus: 'ok', isShortage: true),
    InventoryItem(itemCode: 'ITM-1005', barcode: '6221001001059', nameAr: 'أوميبرازول 20 مجم 14 كبسولة', nameEn: 'Omeprazole 20mg', category: 'معدة', unit: 'علبة', costPrice: 34, salePrice: 46, discountPct: 5, stockQty: 19, reorderLevel: 10, batchNo: 'OM3304', expiryDate: '2027-02-15', daysToExpiry: 52, expiryStatus: 'warning', isShortage: false),
    InventoryItem(itemCode: 'ITM-1006', barcode: '6221001001066', nameAr: 'كاتافلام 50 مجم 20 قرص', nameEn: 'Cataflam 50mg', category: 'مسكنات', unit: 'علبة', costPrice: 52, salePrice: 68, discountPct: 0, stockQty: 0, reorderLevel: 15, batchNo: 'CT7741', expiryDate: '2028-01-29', daysToExpiry: 400, expiryStatus: 'ok', isShortage: true),
    InventoryItem(itemCode: 'ITM-1007', barcode: '6221001001073', nameAr: 'زيرتك 10 مجم 20 قرص', nameEn: 'Zyrtec 10mg', category: 'حساسية', unit: 'علبة', costPrice: 68, salePrice: 89, discountPct: 0, stockQty: 28, reorderLevel: 10, batchNo: 'ZY9921', expiryDate: '2027-01-09', daysToExpiry: 15, expiryStatus: 'critical', isShortage: false),
    InventoryItem(itemCode: 'ITM-1008', barcode: '6221001001080', nameAr: 'فيتامين د3 5000 وحدة', nameEn: 'Vitamin D3 5000', category: 'فيتامينات', unit: 'علبة', costPrice: 110, salePrice: 145, discountPct: 10, stockQty: 54, reorderLevel: 15, batchNo: 'VD6102', expiryDate: '2027-10-11', daysToExpiry: 290, expiryStatus: 'ok', isShortage: false),
    InventoryItem(itemCode: 'ITM-1009', barcode: '6221001001097', nameAr: 'لاروش بوزيه أنثيليوس SPF50', nameEn: 'La Roche Anthelios', category: 'تجميل', unit: 'عبوة', costPrice: 590, salePrice: 760, discountPct: 5, stockQty: 9, reorderLevel: 5, batchNo: 'LR4410', expiryDate: '2027-03-09', daysToExpiry: 74, expiryStatus: 'warning', isShortage: false),
    InventoryItem(itemCode: 'ITM-1010', barcode: '6221001001103', nameAr: 'أنسولين لانتوس سولوستار', nameEn: 'Lantus SoloStar', category: 'سكر', unit: 'قلم', costPrice: 240, salePrice: 295, discountPct: 0, stockQty: 4, reorderLevel: 10, batchNo: 'LN2050', expiryDate: '2027-02-01', daysToExpiry: 38, expiryStatus: 'warning', isShortage: true),
    InventoryItem(itemCode: 'ITM-1011', barcode: '6221001001110', nameAr: 'أوتريفين للكبار نقط أنف', nameEn: 'Otrivin Adult', category: 'أنف وأذن', unit: 'زجاجة', costPrice: 19.5, salePrice: 27, discountPct: 0, stockQty: 63, reorderLevel: 20, batchNo: 'OT1983', expiryDate: '2026-12-21', daysToExpiry: -4, expiryStatus: 'expired', isShortage: false),
  ];

  List<SupplierModel> suppliers = const [
    SupplierModel(code: 'SUP-01', name: 'المتحدة للصيادلة', phone: '0224567890', balanceDue: 48250, totalPurchasesMonth: 142000, lastInvoiceDate: '2026-12-23', paymentTerms: '30 يوم'),
    SupplierModel(code: 'SUP-02', name: 'ابن سينا فارما', phone: '0226789012', balanceDue: 31400, totalPurchasesMonth: 98500, lastInvoiceDate: '2026-12-24', paymentTerms: '45 يوم'),
    SupplierModel(code: 'SUP-03', name: 'فارما أوفر سيز', phone: '0229876543', balanceDue: 19800, totalPurchasesMonth: 64200, lastInvoiceDate: '2026-12-21', paymentTerms: '30 يوم'),
    SupplierModel(code: 'SUP-04', name: 'مخزن الشفاء لتوزيع الأدوية', phone: '01001122334', balanceDue: 8650, totalPurchasesMonth: 29400, lastInvoiceDate: '2026-12-19', paymentTerms: '15 يوم'),
  ];

  List<PurchaseModel> purchases = const [
    PurchaseModel(purNo: 'PUR-4410', supplierName: 'ابن سينا فارما', invoiceDate: '2026-12-24', itemsCount: 24, totalAmount: 18650, paidAmount: 10000, status: 'partial', dueDate: '2027-02-07', notes: 'طلبية مضادات حيوية وأدوية سكر'),
    PurchaseModel(purNo: 'PUR-4409', supplierName: 'المتحدة للصيادلة', invoiceDate: '2026-12-23', itemsCount: 38, totalAmount: 32400, paidAmount: 0, status: 'unpaid', dueDate: '2027-01-22', notes: 'فاتورة شهرية - تحتاج مراجعة الخصم'),
    PurchaseModel(purNo: 'PUR-4408', supplierName: 'فارما أوفر سيز', invoiceDate: '2026-12-21', itemsCount: 19, totalAmount: 14900, paidAmount: 14900, status: 'posted', dueDate: '2027-01-20', notes: 'مسددة بالكامل'),
    PurchaseModel(purNo: 'PUR-4407', supplierName: 'مخزن الشفاء لتوزيع الأدوية', invoiceDate: '2026-12-19', itemsCount: 11, totalAmount: 8650, paidAmount: 0, status: 'pending_review', dueDate: '2027-01-03', notes: 'توجد بونص إضافي قيد التأكيد'),
  ];

  List<CustomerModel> customers = [
    CustomerModel(code: 'CUST-01', name: 'شركة النور للتأمين الطبي', phone: '0223344556', creditBalance: 14850, creditLimit: 20000, lastPaymentDate: '2026-12-13', lastPurchaseDate: '2026-12-25', isOverdue: false),
    CustomerModel(code: 'CUST-02', name: 'أ. محمد عبد الفتاح (آجل شهري)', phone: '01055667788', creditBalance: 2850, creditLimit: 2500, lastPaymentDate: '2026-11-07', lastPurchaseDate: '2026-12-22', isOverdue: true),
    CustomerModel(code: 'CUST-03', name: 'م. هالة السعيد', phone: '01199887766', creditBalance: 1120, creditLimit: 3000, lastPaymentDate: '2026-12-15', lastPurchaseDate: '2026-12-23', isOverdue: false),
    CustomerModel(code: 'CUST-04', name: 'د. عماد شكري (عيادة الأسنان)', phone: '01244556677', creditBalance: 4390, creditLimit: 4000, lastPaymentDate: '2026-11-16', lastPurchaseDate: '2026-12-24', isOverdue: true),
  ];

  List<EmployeeModel> employees = [
    EmployeeModel(empCode: 'EMP01', name: 'د. كريم مصطفى', roleTitle: 'صيدلي أول - شفت صباحي', phone: '01012345678', isActive: true, canApplyDiscount: true, maxDiscountPct: 15, canVoidInvoice: false, canProcessReturn: true, canEditPrice: false),
    EmployeeModel(empCode: 'EMP02', name: 'د. ندى إبراهيم', roleTitle: 'صيدلي - شفت مسائي', phone: '01123456789', isActive: true, canApplyDiscount: true, maxDiscountPct: 10, canVoidInvoice: false, canProcessReturn: false, canEditPrice: false),
    EmployeeModel(empCode: 'EMP03', name: 'محمود سعيد', roleTitle: 'كاشير ومبيعات', phone: '01234567890', isActive: true, canApplyDiscount: true, maxDiscountPct: 5, canVoidInvoice: false, canProcessReturn: false, canEditPrice: false),
    EmployeeModel(empCode: 'EMP04', name: 'يوسف عادل', roleTitle: 'مسؤول مخزون ومشتريات', phone: '01545678901', isActive: true, canApplyDiscount: false, maxDiscountPct: 0, canVoidInvoice: false, canProcessReturn: false, canEditPrice: true),
    EmployeeModel(empCode: 'EMP05', name: 'عمرو فتحي', roleTitle: 'كاشير (متدرب)', phone: '01099887766', isActive: false, canApplyDiscount: false, maxDiscountPct: 0, canVoidInvoice: false, canProcessReturn: false, canEditPrice: false),
  ];

  List<PharmacyAlert> alerts = [
    PharmacyAlert(id: 1, alertType: 'void_invoice', severity: 'critical', title: 'فاتورة ملغاة #INV-90478', message: 'تم إلغاء فاتورة بقيمة 418.00 ج.م بواسطة د. كريم مصطفى بعد الطباعة.', isRead: false, createdAt: '2026-12-25 15:21'),
    PharmacyAlert(id: 2, alertType: 'drawer_variance', severity: 'critical', title: 'عجز في الدرج (125.00 ج.م)', message: 'وردية د. كريم مصطفى (SH-1225-A) أُغلقت بعجز نقدي 125.00 ج.م.', isRead: false, createdAt: '2026-12-25 16:02'),
    PharmacyAlert(id: 3, alertType: 'high_discount', severity: 'warning', title: 'خصم مرتفع (22.0%)', message: 'فاتورة #INV-90480 تحتوي على خصم 22% (الحد المسموح 15%) بواسطة د. ندى إبراهيم.', isRead: false, createdAt: '2026-12-25 18:11'),
    PharmacyAlert(id: 4, alertType: 'expiry', severity: 'critical', title: 'صنف منتهي الصلاحية: أوتريفين للكبار', message: 'تشغيلة OT1983 انتهت منذ 4 أيام (متبقي 63 زجاجة).', isRead: false, createdAt: '2026-12-25 09:00'),
    PharmacyAlert(id: 5, alertType: 'low_stock', severity: 'critical', title: 'نفد من المخزون: كاتافلام 50 مجم', message: 'رصيد كاتافلام 50 مجم وصل إلى 0 علبة — يرجى إضافته للطلبية.', isRead: false, createdAt: '2026-12-25 11:30'),
    PharmacyAlert(id: 6, alertType: 'return_pending', severity: 'warning', title: 'مرتجع ينتظر الاعتماد #INV-90479', message: 'طلب مرتجع أنسولين لانتوس بقيمة 295.00 ج.م من محمود سعيد.', isRead: false, createdAt: '2026-12-25 17:43'),
  ];

  List<CommandModel> commands = [
    CommandModel(id: 101, commandType: 'update_price', targetCode: 'ITM-1008', status: 'executed', requestedBy: 'د. أحمد المنشاوي', agentMessage: 'تم التحديث بأمان في وضع المحاكاة', createdAt: '2026-12-25 14:15', executedAt: '2026-12-25 14:15'),
    CommandModel(id: 102, commandType: 'toggle_employee_status', targetCode: 'EMP05', status: 'pending', requestedBy: 'د. أحمد المنشاوي', agentMessage: 'في انتظار استلام وكيل Helper (VFPOLEDB.1)', createdAt: '2026-12-25 17:50'),
  ];

  List<AuditLogModel> auditLogs = [
    const AuditLogModel(id: 1, actor: 'د. أحمد المنشاوي', action: 'تعديل سعر صنف', target: 'فيتامين د3 5000', details: '138.00 → 145.00 ج.م', createdAt: '2026-12-25 14:15'),
    const AuditLogModel(id: 2, actor: 'د. أحمد المنشاوي', action: 'إيقاف حساب موظف', target: 'عمرو فتحي (EMP05)', details: 'تم إيقاف الصلاحية مؤقتاً', createdAt: '2026-12-25 17:50'),
    const AuditLogModel(id: 3, actor: 'النظام', action: 'تهيئة وضع التجربة', target: 'Helper Monitor', details: 'بيانات محاكاة لبرنامج Helper (Visual FoxPro)', createdAt: '2026-12-25 08:00'),
  ];

  DashboardData buildDashboard() {
    final totalSales = invoices.where((i) => i.invoiceType == 'sale').fold<double>(0, (s, i) => s + i.netTotal);
    final totalReturns = invoices.where((i) => i.invoiceType == 'return').fold<double>(0, (s, i) => s + i.netTotal);
    final netProfit = invoices.where((i) => i.invoiceType != 'void').fold<double>(0, (s, i) => s + i.estimatedProfit);
    final pendingApprovals = invoices.where((i) => i.approvalStatus == 'pending').length;
    final voids = invoices.where((i) => i.invoiceType == 'void').length;
    final shortages = inventory.where((i) => i.isShortage).length;
    final outOfStock = inventory.where((i) => i.stockQty <= 0).length;
    final expiring = inventory.where((i) => i.expiryStatus != 'ok').length;
    final expired = inventory.where((i) => i.expiryStatus == 'expired').length;
    final unread = alerts.where((a) => !a.isRead).length;
    final critical = alerts.where((a) => !a.isRead && a.severity == 'critical').length;
    final pendingCmds = commands.where((c) => c.status == 'pending' || c.status == 'sent').length;

    return DashboardData(
      pharmacyName: settings['pharmacy_name'].toString(),
      branchName: settings['branch_name'].toString(),
      currency: settings['currency'].toString(),
      kpis: {
        'total_sales': totalSales + 22400, // Reflects full shift day volume
        'total_returns': totalReturns,
        'net_sales': (totalSales + 22400) - totalReturns,
        'net_profit': netProfit + 4250,
        'open_drawer_cash': 12960.0,
        'total_variance': -125.0,
        'open_shifts_count': 1,
        'sale_count': 146,
        'void_count': voids,
        'pending_approvals': pendingApprovals,
        'low_stock_count': shortages,
        'out_of_stock_count': outOfStock,
        'expiring_count': expiring,
        'expired_count': expired,
        'suppliers_due': suppliers.fold<double>(0, (s, x) => s + x.balanceDue),
        'customers_credit': customers.fold<double>(0, (s, x) => s + x.creditBalance),
        'unread_alerts': unread,
        'critical_alerts': critical,
        'pending_commands': pendingCmds,
      },
      hourlySales: const [
        HourlySalePoint(label: '08:00', sales: 2450),
        HourlySalePoint(label: '10:00', sales: 4120),
        HourlySalePoint(label: '12:00', sales: 3680),
        HourlySalePoint(label: '14:00', sales: 2940),
        HourlySalePoint(label: '16:00', sales: 5210),
        HourlySalePoint(label: '18:00', sales: 6840),
        HourlySalePoint(label: '20:00', sales: 3910),
      ],
      recentAlerts: alerts.take(4).toList(),
      agentStatus: const AgentStatus(
        agentName: 'Helper-PC-Main (تجريبي)',
        mode: 'demo',
        helperDataPath: r'D:\Helper\Data',
        vfpoledbAvailable: true,
        writeEnabled: false,
        lastSyncAt: 'منذ لحظات',
        lastSyncSummary: 'وضع التجربة الفورية — جاهز للربط بملفات FoxPro DBF',
        tablesSynced: 6,
      ),
    );
  }

  void addCommand(String type, String target, String msg, String actor) {
    commands.insert(
      0,
      CommandModel(
        id: _nextCmdId++,
        commandType: type,
        targetCode: target,
        status: 'pending',
        requestedBy: actor,
        agentMessage: msg,
        createdAt: 'الآن',
      ),
    );
  }

  void addAudit(String actor, String action, String target, String details) {
    auditLogs.insert(
      0,
      AuditLogModel(
        id: _nextAuditId++,
        actor: actor,
        action: action,
        target: target,
        details: details,
        createdAt: 'الآن',
      ),
    );
  }
}
