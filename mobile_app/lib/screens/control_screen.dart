import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ControlScreen extends StatefulWidget {
  final AppState state;
  const ControlScreen({super.key, required this.state});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _openEmployeeDialog(EmployeeModel emp) {
    bool isActive = emp.isActive;
    bool canDisc = emp.canApplyDiscount;
    double maxDisc = emp.maxDiscountPct;
    bool canVoid = emp.canVoidInvoice;
    bool canReturn = emp.canProcessReturn;
    bool canPrice = emp.canEditPrice;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('صلاحيات ${emp.name}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text('${emp.roleTitle} • كود Helper: ${emp.empCode}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const Divider(height: 20),
                SwitchListTile(
                  title: const Text('الحساب نشط (يسمح بالدخول)'),
                  value: isActive,
                  onChanged: (v) => setLocal(() => isActive = v),
                ),
                SwitchListTile(
                  title: const Text('السماح بعمل خصم على الفاتورة'),
                  value: canDisc,
                  onChanged: (v) => setLocal(() => canDisc = v),
                ),
                if (canDisc)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الحد الأقصى للخصم: ${maxDisc.toStringAsFixed(0)}%',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Slider(
                          value: maxDisc.clamp(0, 50),
                          min: 0,
                          max: 50,
                          divisions: 10,
                          onChanged: (v) => setLocal(() => maxDisc = v),
                        ),
                      ],
                    ),
                  ),
                SwitchListTile(
                  title: const Text('صلاحية إلغاء فاتورة (Void)'),
                  value: canVoid,
                  onChanged: (v) => setLocal(() => canVoid = v),
                ),
                SwitchListTile(
                  title: const Text('صلاحية عمل مرتجع'),
                  value: canReturn,
                  onChanged: (v) => setLocal(() => canReturn = v),
                ),
                SwitchListTile(
                  title: const Text('صلاحية تعديل أسعار الأصناف'),
                  value: canPrice,
                  onChanged: (v) => setLocal(() => canPrice = v),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () async {
                    await widget.state.updateEmployeePermissions(emp.empCode, {
                      'is_active': isActive,
                      'can_apply_discount': canDisc,
                      'max_discount_pct': maxDisc,
                      'can_void_invoice': canVoid,
                      'can_process_return': canReturn,
                      'can_edit_price': canPrice,
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('تم إرسال أمر تحديث صلاحيات ${emp.name} إلى Helper')),
                    );
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('حفظ وتطبيق على Helper'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isOwner = s.user?.isOwner ?? false;

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: const [
              Tab(text: 'الموظفين'),
              Tab(text: 'الأوامر'),
              Tab(text: 'السجل'),
              Tab(text: 'الإعدادات'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              // Employees & Permissions tab
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: s.employees.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final emp = s.employees[idx];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: emp.isActive ? AppColors.primaryLight : AppColors.dangerLight,
                                child: Icon(
                                  Icons.person_rounded,
                                  color: emp.isActive ? AppColors.primaryDark : AppColors.danger,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(emp.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                                    Text('${emp.roleTitle} • ${emp.empCode}',
                                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: emp.isActive,
                                onChanged: isOwner
                                    ? (val) => s.updateEmployeePermissions(emp.empCode, {'is_active': val})
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              StatusBadge(
                                label: emp.canApplyDiscount
                                    ? 'خصم حتى ${emp.maxDiscountPct.toStringAsFixed(0)}%'
                                    : 'ممنوع الخصم',
                                color: emp.canApplyDiscount ? AppColors.info : AppColors.textMuted,
                                background: emp.canApplyDiscount ? AppColors.infoLight : AppColors.background,
                              ),
                              StatusBadge(
                                label: emp.canVoidInvoice ? 'يسمح بالإلغاء' : 'ممنوع الإلغاء',
                                color: emp.canVoidInvoice ? AppColors.danger : AppColors.textMuted,
                                background: emp.canVoidInvoice ? AppColors.dangerLight : AppColors.background,
                              ),
                              StatusBadge(
                                label: emp.canProcessReturn ? 'مرتجعات: مسموح' : 'مرتجعات: بموافقة',
                                color: emp.canProcessReturn ? AppColors.warning : AppColors.success,
                                background: emp.canProcessReturn ? AppColors.warningLight : AppColors.successLight,
                              ),
                            ],
                          ),
                          if (isOwner) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => _openEmployeeDialog(emp),
                                icon: const Icon(Icons.admin_panel_settings_outlined, size: 17),
                                label: const Text('تعديل الصلاحيات'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Command Queue tab
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await s.requestFullSync();
                      if (!mounted) return;
                      messenger.showSnackBar(
                        const SnackBar(content: Text('تم إرسال أمر مزامنة كاملة لوكيل Helper')),
                      );
                    },
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('طلب مزامنة فورية من Helper الآن'),
                  ),
                  const SizedBox(height: 12),
                  ...s.commands.map(
                    (cmd) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${cmd.typeLabelAr} (#${cmd.id})',
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                                  _cmdStatusBadge(cmd.status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('الهدف: ${cmd.targetCode} • بواسطة: ${cmd.requestedBy}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              if (cmd.agentMessage.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(cmd.agentMessage,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
                              ],
                              if (isOwner && (cmd.status == 'pending' || cmd.status == 'sent'))
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed: () => s.cancelCommand(cmd.id),
                                    child: const Text('إلغاء الأمر', style: TextStyle(color: AppColors.danger)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Audit Log tab
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: s.auditLogs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final log = s.auditLogs[idx];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.background,
                        child: Icon(Icons.history_rounded, color: AppColors.primaryDark, size: 20),
                      ),
                      title: Text(log.action, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                      subtitle: Text('${log.actor} • ${log.target}\n${log.details}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35)),
                      isThreeLine: true,
                      trailing: Text(log.createdAt, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                    ),
                  );
                },
              ),

              // Settings tab
              _SettingsTab(state: s),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cmdStatusBadge(String status) {
    switch (status) {
      case 'executed':
        return const StatusBadge(label: 'تم التنفيذ', color: AppColors.success, background: AppColors.successLight);
      case 'failed':
        return const StatusBadge(label: 'فشل', color: AppColors.danger, background: AppColors.dangerLight);
      case 'cancelled':
        return const StatusBadge(label: 'ملغي', color: AppColors.textMuted, background: AppColors.background);
      case 'sent':
      case 'executing':
        return const StatusBadge(label: 'جاري التنفيذ', color: AppColors.info, background: AppColors.infoLight);
      default:
        return const StatusBadge(label: 'في الانتظار', color: AppColors.warning, background: AppColors.warningLight);
    }
  }
}

class _SettingsTab extends StatelessWidget {
  final AppState state;
  const _SettingsTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final cfg = state.settings;
    final isOwner = state.user?.isOwner ?? false;
    final maxDisc = ((cfg['max_discount_pct'] ?? 15) as num).toDouble();
    final varianceLimit = ((cfg['drawer_variance_limit'] ?? 50) as num).toDouble();
    final expiryDays = ((cfg['expiry_warning_days'] ?? 90) as num).toInt();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.verified_user_rounded, color: AppColors.primaryDark),
            ),
            title: Text(state.user?.fullName ?? '', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${state.user?.roleLabelAr ?? ''} • ${state.isDemoMode ? 'وضع التجربة' : state.serverUrl}'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                title: const Text('حد تنبيه الخصم المرتفع'),
                trailing: Text('${maxDisc.toStringAsFixed(0)}%',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
              ),
              ListTile(
                title: const Text('حد تنبيه عجز/زيادة الدرج'),
                trailing: Text(formatMoney(varianceLimit),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
              ),
              ListTile(
                title: const Text('التنبيه قبل انتهاء الصلاحية'),
                trailing: Text('$expiryDays يوم',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('إشعار عند إلغاء أي فاتورة'),
                value: cfg['notify_voided_invoice'] != false,
                onChanged: isOwner
                    ? (v) => state.updateSettings({'notify_voided_invoice': v})
                    : null,
              ),
              SwitchListTile(
                title: const Text('إشعار عند الخصومات المرتفعة'),
                value: cfg['notify_high_discount'] != false,
                onChanged: isOwner
                    ? (v) => state.updateSettings({'notify_high_discount': v})
                    : null,
              ),
              SwitchListTile(
                title: const Text('إشعار عند عجز الدرج'),
                value: cfg['notify_drawer_variance'] != false,
                onChanged: isOwner
                    ? (v) => state.updateSettings({'notify_drawer_variance': v})
                    : null,
              ),
              SwitchListTile(
                title: const Text('إشعار النواقص وقرب الصلاحية'),
                value: cfg['notify_expiry'] != false,
                onChanged: isOwner
                    ? (v) => state.updateSettings({'notify_expiry': v, 'notify_low_stock': v})
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            side: const BorderSide(color: AppColors.danger),
          ),
          onPressed: () => state.logout(),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('تسجيل الخروج / تغيير السيرفر'),
        ),
      ],
    );
  }
}
