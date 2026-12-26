import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/models.dart';
import 'api_service.dart';
import 'demo_data.dart';

class AppState extends ChangeNotifier {
  static const _prefServerUrl = 'helper_server_url';
  static const _prefToken = 'helper_token';
  static const _prefDemoMode = 'helper_demo_mode';

  String serverUrl = 'http://192.168.1.100:8000';
  bool isAuthenticated = false;
  bool isDemoMode = false;
  bool isLoading = false;
  bool wsConnected = false;
  String? lastError;

  UserProfile? user;
  DashboardData? dashboard;
  List<InvoiceModel> invoices = [];
  List<ShiftModel> shifts = [];
  List<InventoryItem> inventory = [];
  List<SupplierModel> suppliers = [];
  List<PurchaseModel> purchases = [];
  List<CustomerModel> customers = [];
  List<EmployeeModel> employees = [];
  List<PharmacyAlert> alerts = [];
  List<CommandModel> commands = [];
  List<AuditLogModel> auditLogs = [];
  Map<String, dynamic> settings = {};

  final DemoStore _demo = DemoStore();
  ApiService? _api;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSub;

  // Callback for surfacing real-time critical alert snackbars from MainShell
  void Function(String title, String severity)? onLiveBanner;

  int get unreadAlertsCount => alerts.where((a) => !a.isRead).length;
  int get pendingApprovalsCount =>
      invoices.where((i) => i.approvalStatus == 'pending').length;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    serverUrl = prefs.getString(_prefServerUrl) ?? serverUrl;
    final savedDemo = prefs.getBool(_prefDemoMode) ?? false;
    final savedToken = prefs.getString(_prefToken);

    if (savedDemo) {
      await enterDemoMode(persist: false);
      return;
    }

    if (savedToken != null && savedToken.isNotEmpty) {
      _api = ApiService(baseUrl: serverUrl, token: savedToken);
      try {
        final me = await _api!.get('/api/auth/me');
        user = UserProfile.fromJson(Map<String, dynamic>.from(me));
        isAuthenticated = true;
        isDemoMode = false;
        await refreshAll();
        _connectWebSocket();
      } catch (_) {
        await logout();
      }
    }
    notifyListeners();
  }

  Future<void> login({
    required String url,
    required String username,
    required String password,
  }) async {
    isLoading = true;
    lastError = null;
    notifyListeners();
    try {
      serverUrl = url.trim();
      _api = ApiService(baseUrl: serverUrl);
      final data = await _api!.login(username.trim(), password);
      final token = data['access_token'].toString();
      _api!.token = token;
      user = UserProfile.fromJson(Map<String, dynamic>.from(data['user']));
      isAuthenticated = true;
      isDemoMode = false;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefServerUrl, serverUrl);
      await prefs.setString(_prefToken, token);
      await prefs.setBool(_prefDemoMode, false);

      await refreshAll();
      _connectWebSocket();
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> enterDemoMode({bool persist = true}) async {
    isDemoMode = true;
    isAuthenticated = true;
    lastError = null;
    user = const UserProfile(
      id: 0,
      username: 'owner',
      fullName: 'د. أحمد المنشاوي (صاحب الصيدلية)',
      role: 'owner',
    );
    if (persist) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefDemoMode, true);
    }
    _syncFromDemo();
    notifyListeners();
  }

  Future<void> logout() async {
    _disconnectWebSocket();
    isAuthenticated = false;
    isDemoMode = false;
    user = null;
    _api = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefToken);
    await prefs.setBool(_prefDemoMode, false);
    notifyListeners();
  }

  void _connectWebSocket() {
    if (isDemoMode || _api == null) return;
    _disconnectWebSocket();
    try {
      _wsChannel = WebSocketChannel.connect(Uri.parse(_api!.wsUrl()));
      wsConnected = true;
      _wsSub = _wsChannel!.stream.listen(
        (event) {
          try {
            final map = jsonDecode(event.toString()) as Map<String, dynamic>;
            final evt = map['event']?.toString() ?? '';
            final data = map['data'];
            if (evt == 'alert_created' && data is Map) {
              final title = data['title']?.toString() ?? 'تنبيه جديد';
              final severity = data['severity']?.toString() ?? 'warning';
              onLiveBanner?.call(title, severity);
              refreshAll();
            } else if (evt == 'sync_completed' ||
                evt == 'invoice_updated' ||
                evt == 'inventory_updated' ||
                evt == 'command_updated' ||
                evt == 'employee_updated' ||
                evt == 'customer_updated') {
              refreshAll();
            }
          } catch (_) {}
        },
        onError: (_) {
          wsConnected = false;
          notifyListeners();
        },
        onDone: () {
          wsConnected = false;
          notifyListeners();
        },
      );
    } catch (_) {
      wsConnected = false;
    }
  }

  void _disconnectWebSocket() {
    _wsSub?.cancel();
    _wsSub = null;
    _wsChannel?.sink.close();
    _wsChannel = null;
    wsConnected = false;
  }

  void _syncFromDemo() {
    dashboard = _demo.buildDashboard();
    invoices = List<InvoiceModel>.from(_demo.invoices);
    shifts = List<ShiftModel>.from(_demo.shifts);
    inventory = List<InventoryItem>.from(_demo.inventory);
    suppliers = List<SupplierModel>.from(_demo.suppliers);
    purchases = List<PurchaseModel>.from(_demo.purchases);
    customers = List<CustomerModel>.from(_demo.customers);
    employees = List<EmployeeModel>.from(_demo.employees);
    alerts = List<PharmacyAlert>.from(_demo.alerts);
    commands = List<CommandModel>.from(_demo.commands);
    auditLogs = List<AuditLogModel>.from(_demo.auditLogs);
    settings = Map<String, dynamic>.from(_demo.settings);
  }

  Future<void> refreshAll() async {
    if (isDemoMode) {
      _syncFromDemo();
      notifyListeners();
      return;
    }
    if (_api == null) return;
    isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api!.get('/api/dashboard/summary'),
        _api!.get('/api/sales/invoices'),
        _api!.get('/api/sales/shifts'),
        _api!.get('/api/inventory/items?filter_type=all'),
        _api!.get('/api/accounts/suppliers'),
        _api!.get('/api/accounts/purchases'),
        _api!.get('/api/accounts/customers'),
        _api!.get('/api/control/employees'),
        _api!.get('/api/alerts'),
        _api!.get('/api/control/commands'),
        _api!.get('/api/control/audit-logs'),
        _api!.get('/api/control/settings'),
      ]);
      dashboard = DashboardData.fromJson(Map<String, dynamic>.from(results[0]));
      invoices = (results[1] as List).map((e) => InvoiceModel.fromJson(Map<String, dynamic>.from(e))).toList();
      shifts = (results[2] as List).map((e) => ShiftModel.fromJson(Map<String, dynamic>.from(e))).toList();
      inventory = (results[3] as List).map((e) => InventoryItem.fromJson(Map<String, dynamic>.from(e))).toList();
      suppliers = (results[4] as List).map((e) => SupplierModel.fromJson(Map<String, dynamic>.from(e))).toList();
      purchases = (results[5] as List).map((e) => PurchaseModel.fromJson(Map<String, dynamic>.from(e))).toList();
      customers = (results[6] as List).map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e))).toList();
      employees = (results[7] as List).map((e) => EmployeeModel.fromJson(Map<String, dynamic>.from(e))).toList();
      alerts = (results[8] as List).map((e) => PharmacyAlert.fromJson(Map<String, dynamic>.from(e))).toList();
      commands = (results[9] as List).map((e) => CommandModel.fromJson(Map<String, dynamic>.from(e))).toList();
      auditLogs = (results[10] as List).map((e) => AuditLogModel.fromJson(Map<String, dynamic>.from(e))).toList();
      settings = Map<String, dynamic>.from(results[11]);
      lastError = null;
    } catch (e) {
      lastError = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<InvoiceModel> fetchInvoiceDetail(String invNo) async {
    if (isDemoMode) {
      return _demo.invoices.firstWhere((i) => i.invNo == invNo);
    }
    final data = await _api!.get('/api/sales/invoices/$invNo');
    return InvoiceModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> decideInvoice(String invNo, bool approve, String note) async {
    if (isDemoMode) {
      final inv = _demo.invoices.firstWhere((i) => i.invNo == invNo);
      inv.approvalStatus = approve ? 'approved' : 'rejected';
      if (note.isNotEmpty) inv.notes = note;
      _demo.addCommand(
        approve ? 'approve_invoice' : 'reject_invoice',
        invNo,
        'تمت جدولة الأمر في وضع التجربة لـ Helper',
        user?.fullName ?? 'المالك',
      );
      _demo.addAudit(user?.fullName ?? 'المالك', approve ? 'اعتماد مرتجع/فاتورة' : 'رفض مرتجع/فاتورة', invNo, note);
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.post('/api/sales/invoices/$invNo/${approve ? 'approve' : 'reject'}', {'note': note});
    await refreshAll();
  }

  Future<void> updateItemPrice(String itemCode, double salePrice, double discountPct, String note) async {
    if (isDemoMode) {
      final item = _demo.inventory.firstWhere((i) => i.itemCode == itemCode);
      final oldPrice = item.salePrice;
      item.salePrice = salePrice;
      item.discountPct = discountPct;
      _demo.addCommand('update_price', itemCode, 'السعر الجديد: $salePrice ج.م | خصم: $discountPct%', user?.fullName ?? 'المالك');
      _demo.addAudit(user?.fullName ?? 'المالك', 'تعديل سعر صنف', '${item.nameAr} ($itemCode)', '$oldPrice → $salePrice ج.م');
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.put('/api/inventory/items/$itemCode/price', {
      'sale_price': salePrice,
      'discount_pct': discountPct,
      'note': note,
    });
    await refreshAll();
  }

  Future<void> recordCustomerPayment(String custCode, double amount, String method, String notes) async {
    if (isDemoMode) {
      final c = _demo.customers.firstWhere((x) => x.code == custCode);
      c.creditBalance = (c.creditBalance - amount).clamp(0, double.infinity);
      c.isOverdue = c.creditBalance > c.creditLimit;
      c.lastPaymentDate = 'اليوم';
      _demo.addCommand('record_customer_payment', custCode, 'سداد $amount ج.م ($method)', user?.fullName ?? 'المالك');
      _demo.addAudit(user?.fullName ?? 'المالك', 'تسجيل سداد عميل آجل', c.name, 'مبلغ $amount ج.م | متبقي ${c.creditBalance.toStringAsFixed(2)} ج.م');
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.post('/api/accounts/customers/$custCode/payment', {
      'amount': amount,
      'payment_method': method,
      'notes': notes,
    });
    await refreshAll();
  }

  Future<void> updateEmployeePermissions(String empCode, Map<String, dynamic> updates) async {
    if (isDemoMode) {
      final e = _demo.employees.firstWhere((x) => x.empCode == empCode);
      if (updates.containsKey('is_active')) e.isActive = updates['is_active'] as bool;
      if (updates.containsKey('can_apply_discount')) e.canApplyDiscount = updates['can_apply_discount'] as bool;
      if (updates.containsKey('max_discount_pct')) e.maxDiscountPct = (updates['max_discount_pct'] as num).toDouble();
      if (updates.containsKey('can_void_invoice')) e.canVoidInvoice = updates['can_void_invoice'] as bool;
      if (updates.containsKey('can_process_return')) e.canProcessReturn = updates['can_process_return'] as bool;
      if (updates.containsKey('can_edit_price')) e.canEditPrice = updates['can_edit_price'] as bool;
      _demo.addCommand(
        updates.length == 1 && updates.containsKey('is_active')
            ? 'toggle_employee_status'
            : 'update_employee_permissions',
        empCode,
        'تحديث صلاحيات ${e.name} لبرنامج Helper',
        user?.fullName ?? 'المالك',
      );
      _demo.addAudit(user?.fullName ?? 'المالك', 'تعديل صلاحيات موظف', '${e.name} ($empCode)', updates.toString());
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.put('/api/control/employees/$empCode', updates);
    await refreshAll();
  }

  Future<void> requestFullSync() async {
    if (isDemoMode) {
      _demo.addCommand('request_full_sync', 'ALL', 'تم طلب مزامنة فورية كاملة من Helper', user?.fullName ?? 'المالك');
      _demo.addAudit(user?.fullName ?? 'المالك', 'طلب مزامنة فورية', 'Helper Agent', 'مزامنة كاملة');
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.post('/api/control/commands/request-sync');
    await refreshAll();
  }

  Future<void> cancelCommand(int cmdId) async {
    if (isDemoMode) {
      final cmd = _demo.commands.firstWhere((c) => c.id == cmdId);
      cmd.status = 'cancelled';
      cmd.agentMessage = 'تم الإلغاء بواسطة المالك';
      _demo.addAudit(user?.fullName ?? 'المالك', 'إلغاء أمر', 'CMD-$cmdId', cmd.typeLabelAr);
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.post('/api/control/commands/$cmdId/cancel');
    await refreshAll();
  }

  Future<void> markAlertRead(int alertId) async {
    if (isDemoMode) {
      final a = _demo.alerts.firstWhere((x) => x.id == alertId);
      a.isRead = true;
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.post('/api/alerts/$alertId/read');
    await refreshAll();
  }

  Future<void> markAllAlertsRead() async {
    if (isDemoMode) {
      for (final a in _demo.alerts) {
        a.isRead = true;
      }
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.post('/api/alerts/mark-all-read');
    await refreshAll();
  }

  Future<void> updateSettings(Map<String, dynamic> updates) async {
    if (isDemoMode) {
      _demo.settings.addAll(updates);
      _demo.addAudit(user?.fullName ?? 'المالك', 'تعديل إعدادات التنبيهات', 'Settings', updates.toString());
      _syncFromDemo();
      notifyListeners();
      return;
    }
    await _api!.put('/api/control/settings', updates);
    await refreshAll();
  }

  @override
  void dispose() {
    _disconnectWebSocket();
    super.dispose();
  }
}
