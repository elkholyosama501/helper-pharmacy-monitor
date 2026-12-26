class UserProfile {
  final int id;
  final String username;
  final String fullName;
  final String role;

  const UserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
  });

  bool get canControl => role == 'owner' || role == 'manager';
  bool get isOwner => role == 'owner';

  String get roleLabelAr {
    switch (role) {
      case 'owner':
        return 'مالك الصيدلية';
      case 'manager':
        return 'مدير الفرع';
      default:
        return 'مشاهد فقط';
    }
  }

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: (j['id'] ?? 0) as int,
        username: (j['username'] ?? '').toString(),
        fullName: (j['full_name'] ?? '').toString(),
        role: (j['role'] ?? 'viewer').toString(),
      );
}

class DashboardData {
  final String pharmacyName;
  final String branchName;
  final String currency;
  final Map<String, dynamic> kpis;
  final List<HourlySalePoint> hourlySales;
  final List<PharmacyAlert> recentAlerts;
  final AgentStatus agentStatus;

  const DashboardData({
    required this.pharmacyName,
    required this.branchName,
    required this.currency,
    required this.kpis,
    required this.hourlySales,
    required this.recentAlerts,
    required this.agentStatus,
  });

  double numKpi(String key) => ((kpis[key] ?? 0) as num).toDouble();
  int intKpi(String key) => ((kpis[key] ?? 0) as num).toInt();

  factory DashboardData.fromJson(Map<String, dynamic> j) => DashboardData(
        pharmacyName: (j['pharmacy_name'] ?? 'صيدلية الأمل').toString(),
        branchName: (j['branch_name'] ?? 'الفرع الرئيسي').toString(),
        currency: (j['currency'] ?? 'ج.م').toString(),
        kpis: Map<String, dynamic>.from(j['kpis'] ?? {}),
        hourlySales: ((j['hourly_sales'] ?? []) as List)
            .map((e) => HourlySalePoint.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        recentAlerts: ((j['recent_alerts'] ?? []) as List)
            .map((e) => PharmacyAlert.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        agentStatus: AgentStatus.fromJson(
            Map<String, dynamic>.from(j['agent_status'] ?? {})),
      );
}

class HourlySalePoint {
  final String label;
  final double sales;
  const HourlySalePoint({required this.label, required this.sales});

  factory HourlySalePoint.fromJson(Map<String, dynamic> j) => HourlySalePoint(
        label: (j['label'] ?? '').toString(),
        sales: ((j['sales'] ?? 0) as num).toDouble(),
      );
}

class AgentStatus {
  final String agentName;
  final String mode;
  final String helperDataPath;
  final bool vfpoledbAvailable;
  final bool writeEnabled;
  final String? lastHeartbeat;
  final String? lastSyncAt;
  final String lastSyncSummary;
  final int tablesSynced;

  const AgentStatus({
    required this.agentName,
    required this.mode,
    required this.helperDataPath,
    required this.vfpoledbAvailable,
    required this.writeEnabled,
    this.lastHeartbeat,
    this.lastSyncAt,
    required this.lastSyncSummary,
    required this.tablesSynced,
  });

  factory AgentStatus.fromJson(Map<String, dynamic> j) => AgentStatus(
        agentName: (j['agent_name'] ?? 'Helper-PC-Main').toString(),
        mode: (j['mode'] ?? 'demo').toString(),
        helperDataPath: (j['helper_data_path'] ?? r'D:\Helper\Data').toString(),
        vfpoledbAvailable: j['vfpoledb_available'] == 1 || j['vfpoledb_available'] == true,
        writeEnabled: j['write_enabled'] == 1 || j['write_enabled'] == true,
        lastHeartbeat: j['last_heartbeat']?.toString(),
        lastSyncAt: j['last_sync_at']?.toString(),
        lastSyncSummary: (j['last_sync_summary'] ?? 'في انتظار المزامنة').toString(),
        tablesSynced: ((j['tables_synced'] ?? 0) as num).toInt(),
      );
}

class InvoiceModel {
  final String invNo;
  final String invoiceType; // sale | return | void
  final String paymentMethod;
  final String cashierName;
  final String customerName;
  final String shiftCode;
  final int itemsCount;
  final double subtotal;
  final double discountAmount;
  final double discountPct;
  final double netTotal;
  final double estimatedProfit;
  String approvalStatus; // auto_approved | pending | approved | rejected
  String notes;
  final String createdAt;
  final List<InvoiceItemLine> items;

  InvoiceModel({
    required this.invNo,
    required this.invoiceType,
    required this.paymentMethod,
    required this.cashierName,
    required this.customerName,
    required this.shiftCode,
    required this.itemsCount,
    required this.subtotal,
    required this.discountAmount,
    required this.discountPct,
    required this.netTotal,
    required this.estimatedProfit,
    required this.approvalStatus,
    required this.notes,
    required this.createdAt,
    this.items = const [],
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> j) => InvoiceModel(
        invNo: (j['helper_inv_no'] ?? '').toString(),
        invoiceType: (j['invoice_type'] ?? 'sale').toString(),
        paymentMethod: (j['payment_method'] ?? 'cash').toString(),
        cashierName: (j['cashier_name'] ?? '').toString(),
        customerName: (j['customer_name'] ?? 'عميل نقدي').toString(),
        shiftCode: (j['shift_code'] ?? '').toString(),
        itemsCount: ((j['items_count'] ?? 1) as num).toInt(),
        subtotal: ((j['subtotal'] ?? 0) as num).toDouble(),
        discountAmount: ((j['discount_amount'] ?? 0) as num).toDouble(),
        discountPct: ((j['discount_pct'] ?? 0) as num).toDouble(),
        netTotal: ((j['net_total'] ?? 0) as num).toDouble(),
        estimatedProfit: ((j['estimated_profit'] ?? 0) as num).toDouble(),
        approvalStatus: (j['approval_status'] ?? 'auto_approved').toString(),
        notes: (j['notes'] ?? '').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
        items: ((j['items'] ?? []) as List)
            .map((e) => InvoiceItemLine.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class InvoiceItemLine {
  final String itemCode;
  final String itemName;
  final double quantity;
  final double unitPrice;
  final double discountPct;
  final double lineTotal;

  const InvoiceItemLine({
    required this.itemCode,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.discountPct,
    required this.lineTotal,
  });

  factory InvoiceItemLine.fromJson(Map<String, dynamic> j) => InvoiceItemLine(
        itemCode: (j['item_code'] ?? '').toString(),
        itemName: (j['item_name'] ?? '').toString(),
        quantity: ((j['quantity'] ?? 1) as num).toDouble(),
        unitPrice: ((j['unit_price'] ?? 0) as num).toDouble(),
        discountPct: ((j['discount_pct'] ?? 0) as num).toDouble(),
        lineTotal: ((j['line_total'] ?? 0) as num).toDouble(),
      );
}

class ShiftModel {
  final String shiftCode;
  final String cashierName;
  final String openedAt;
  final String? closedAt;
  final String status;
  final double openingCash;
  final double expectedCash;
  final double? actualCash;
  final double? variance;
  final double cashSales;
  final double cardSales;
  final double creditSales;
  final double returnsTotal;
  final int invoicesCount;

  const ShiftModel({
    required this.shiftCode,
    required this.cashierName,
    required this.openedAt,
    this.closedAt,
    required this.status,
    required this.openingCash,
    required this.expectedCash,
    this.actualCash,
    this.variance,
    required this.cashSales,
    required this.cardSales,
    required this.creditSales,
    required this.returnsTotal,
    required this.invoicesCount,
  });

  factory ShiftModel.fromJson(Map<String, dynamic> j) => ShiftModel(
        shiftCode: (j['helper_shift_code'] ?? '').toString(),
        cashierName: (j['cashier_name'] ?? '').toString(),
        openedAt: (j['opened_at'] ?? '').toString(),
        closedAt: j['closed_at']?.toString(),
        status: (j['status'] ?? 'open').toString(),
        openingCash: ((j['opening_cash'] ?? 0) as num).toDouble(),
        expectedCash: ((j['expected_cash'] ?? 0) as num).toDouble(),
        actualCash: j['actual_cash'] == null ? null : (j['actual_cash'] as num).toDouble(),
        variance: j['variance'] == null ? null : (j['variance'] as num).toDouble(),
        cashSales: ((j['cash_sales'] ?? 0) as num).toDouble(),
        cardSales: ((j['card_sales'] ?? 0) as num).toDouble(),
        creditSales: ((j['credit_sales'] ?? 0) as num).toDouble(),
        returnsTotal: ((j['returns_total'] ?? 0) as num).toDouble(),
        invoicesCount: ((j['invoices_count'] ?? 0) as num).toInt(),
      );
}

class InventoryItem {
  final String itemCode;
  final String barcode;
  final String nameAr;
  final String nameEn;
  final String category;
  final String unit;
  final double costPrice;
  double salePrice;
  double discountPct;
  final double stockQty;
  final double reorderLevel;
  final String batchNo;
  final String? expiryDate;
  final int? daysToExpiry;
  final String expiryStatus; // ok | warning | critical | expired
  final bool isShortage;

  InventoryItem({
    required this.itemCode,
    required this.barcode,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.unit,
    required this.costPrice,
    required this.salePrice,
    required this.discountPct,
    required this.stockQty,
    required this.reorderLevel,
    required this.batchNo,
    this.expiryDate,
    this.daysToExpiry,
    required this.expiryStatus,
    required this.isShortage,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> j) => InventoryItem(
        itemCode: (j['helper_item_code'] ?? '').toString(),
        barcode: (j['barcode'] ?? '').toString(),
        nameAr: (j['name_ar'] ?? '').toString(),
        nameEn: (j['name_en'] ?? '').toString(),
        category: (j['category'] ?? 'أدوية').toString(),
        unit: (j['unit'] ?? 'علبة').toString(),
        costPrice: ((j['cost_price'] ?? 0) as num).toDouble(),
        salePrice: ((j['sale_price'] ?? 0) as num).toDouble(),
        discountPct: ((j['discount_pct'] ?? 0) as num).toDouble(),
        stockQty: ((j['stock_qty'] ?? 0) as num).toDouble(),
        reorderLevel: ((j['reorder_level'] ?? 10) as num).toDouble(),
        batchNo: (j['batch_no'] ?? '').toString(),
        expiryDate: j['expiry_date']?.toString(),
        daysToExpiry: j['days_to_expiry'] == null ? null : (j['days_to_expiry'] as num).toInt(),
        expiryStatus: (j['expiry_status'] ?? 'ok').toString(),
        isShortage: j['is_shortage'] == true || ((j['stock_qty'] ?? 0) as num) <= ((j['reorder_level'] ?? 10) as num),
      );
}

class SupplierModel {
  final String code;
  final String name;
  final String phone;
  final double balanceDue;
  final double totalPurchasesMonth;
  final String? lastInvoiceDate;
  final String paymentTerms;

  const SupplierModel({
    required this.code,
    required this.name,
    required this.phone,
    required this.balanceDue,
    required this.totalPurchasesMonth,
    this.lastInvoiceDate,
    required this.paymentTerms,
  });

  factory SupplierModel.fromJson(Map<String, dynamic> j) => SupplierModel(
        code: (j['helper_sup_code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        balanceDue: ((j['balance_due'] ?? 0) as num).toDouble(),
        totalPurchasesMonth: ((j['total_purchases_month'] ?? 0) as num).toDouble(),
        lastInvoiceDate: j['last_invoice_date']?.toString(),
        paymentTerms: (j['payment_terms'] ?? '30 يوم').toString(),
      );
}

class PurchaseModel {
  final String purNo;
  final String supplierName;
  final String invoiceDate;
  final int itemsCount;
  final double totalAmount;
  final double paidAmount;
  final String status;
  final String? dueDate;
  final String notes;

  const PurchaseModel({
    required this.purNo,
    required this.supplierName,
    required this.invoiceDate,
    required this.itemsCount,
    required this.totalAmount,
    required this.paidAmount,
    required this.status,
    this.dueDate,
    required this.notes,
  });

  double get remaining => (totalAmount - paidAmount).clamp(0, totalAmount);

  factory PurchaseModel.fromJson(Map<String, dynamic> j) => PurchaseModel(
        purNo: (j['helper_pur_no'] ?? '').toString(),
        supplierName: (j['supplier_name'] ?? '').toString(),
        invoiceDate: (j['invoice_date'] ?? '').toString(),
        itemsCount: ((j['items_count'] ?? 0) as num).toInt(),
        totalAmount: ((j['total_amount'] ?? 0) as num).toDouble(),
        paidAmount: ((j['paid_amount'] ?? 0) as num).toDouble(),
        status: (j['status'] ?? 'posted').toString(),
        dueDate: j['due_date']?.toString(),
        notes: (j['notes'] ?? '').toString(),
      );
}

class CustomerModel {
  final String code;
  final String name;
  final String phone;
  double creditBalance;
  final double creditLimit;
  String? lastPaymentDate;
  final String? lastPurchaseDate;
  bool isOverdue;

  CustomerModel({
    required this.code,
    required this.name,
    required this.phone,
    required this.creditBalance,
    required this.creditLimit,
    this.lastPaymentDate,
    this.lastPurchaseDate,
    required this.isOverdue,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> j) => CustomerModel(
        code: (j['helper_cust_code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        creditBalance: ((j['credit_balance'] ?? 0) as num).toDouble(),
        creditLimit: ((j['credit_limit'] ?? 2000) as num).toDouble(),
        lastPaymentDate: j['last_payment_date']?.toString(),
        lastPurchaseDate: j['last_purchase_date']?.toString(),
        isOverdue: j['is_overdue'] == 1 || j['is_overdue'] == true,
      );
}

class EmployeeModel {
  final String empCode;
  final String name;
  final String roleTitle;
  final String phone;
  bool isActive;
  bool canApplyDiscount;
  double maxDiscountPct;
  bool canVoidInvoice;
  bool canProcessReturn;
  bool canEditPrice;

  EmployeeModel({
    required this.empCode,
    required this.name,
    required this.roleTitle,
    required this.phone,
    required this.isActive,
    required this.canApplyDiscount,
    required this.maxDiscountPct,
    required this.canVoidInvoice,
    required this.canProcessReturn,
    required this.canEditPrice,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> j) => EmployeeModel(
        empCode: (j['helper_emp_code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        roleTitle: (j['role_title'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        isActive: j['is_active'] == 1 || j['is_active'] == true,
        canApplyDiscount: j['can_apply_discount'] == 1 || j['can_apply_discount'] == true,
        maxDiscountPct: ((j['max_discount_pct'] ?? 10) as num).toDouble(),
        canVoidInvoice: j['can_void_invoice'] == 1 || j['can_void_invoice'] == true,
        canProcessReturn: j['can_process_return'] == 1 || j['can_process_return'] == true,
        canEditPrice: j['can_edit_price'] == 1 || j['can_edit_price'] == true,
      );
}

class PharmacyAlert {
  final int id;
  final String alertType;
  final String severity; // critical | warning | info
  final String title;
  final String message;
  bool isRead;
  final String createdAt;

  PharmacyAlert({
    required this.id,
    required this.alertType,
    required this.severity,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory PharmacyAlert.fromJson(Map<String, dynamic> j) => PharmacyAlert(
        id: ((j['id'] ?? 0) as num).toInt(),
        alertType: (j['alert_type'] ?? 'system').toString(),
        severity: (j['severity'] ?? 'info').toString(),
        title: (j['title'] ?? '').toString(),
        message: (j['message'] ?? '').toString(),
        isRead: j['is_read'] == 1 || j['is_read'] == true,
        createdAt: (j['created_at'] ?? '').toString(),
      );
}

class CommandModel {
  final int id;
  final String commandType;
  final String targetCode;
  String status;
  final String requestedBy;
  String agentMessage;
  final String createdAt;
  final String? executedAt;

  CommandModel({
    required this.id,
    required this.commandType,
    required this.targetCode,
    required this.status,
    required this.requestedBy,
    required this.agentMessage,
    required this.createdAt,
    this.executedAt,
  });

  String get typeLabelAr {
    switch (commandType) {
      case 'update_price':
        return 'تعديل سعر صنف';
      case 'update_item_discount':
        return 'تعديل خصم صنف';
      case 'approve_invoice':
        return 'اعتماد فاتورة/مرتجع';
      case 'reject_invoice':
        return 'رفض فاتورة/مرتجع';
      case 'toggle_employee_status':
        return 'تفعيل/إيقاف موظف';
      case 'update_employee_permissions':
        return 'تحديث صلاحيات موظف';
      case 'record_customer_payment':
        return 'ترحيل سداد عميل';
      case 'request_full_sync':
        return 'مزامنة فورية كاملة';
      default:
        return commandType;
    }
  }

  factory CommandModel.fromJson(Map<String, dynamic> j) => CommandModel(
        id: ((j['id'] ?? 0) as num).toInt(),
        commandType: (j['command_type'] ?? '').toString(),
        targetCode: (j['target_code'] ?? '').toString(),
        status: (j['status'] ?? 'pending').toString(),
        requestedBy: (j['requested_by'] ?? '').toString(),
        agentMessage: (j['agent_message'] ?? '').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
        executedAt: j['executed_at']?.toString(),
      );
}

class AuditLogModel {
  final int id;
  final String actor;
  final String action;
  final String target;
  final String details;
  final String createdAt;

  const AuditLogModel({
    required this.id,
    required this.actor,
    required this.action,
    required this.target,
    required this.details,
    required this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> j) => AuditLogModel(
        id: ((j['id'] ?? 0) as num).toInt(),
        actor: (j['actor'] ?? '').toString(),
        action: (j['action'] ?? '').toString(),
        target: (j['target'] ?? '').toString(),
        details: (j['details'] ?? '').toString(),
        createdAt: (j['created_at'] ?? '').toString(),
      );
}
