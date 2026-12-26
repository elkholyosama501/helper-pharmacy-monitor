import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AccountsScreen extends StatefulWidget {
  final AppState state;
  const AccountsScreen({super.key, required this.state});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _openPaymentDialog(CustomerModel cust) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String method = 'cash';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('تسجيل سداد — ${cust.name}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المديونية الحالية: ${formatMoney(cust.creditBalance)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.danger)),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'المبلغ المدفوع (ج.م)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'طريقة السداد'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('نقدي (كاش)')),
                  DropdownMenuItem(value: 'vodafone_cash', child: Text('فودافون كاش')),
                  DropdownMenuItem(value: 'bank_transfer', child: Text('تحويل بنكي / InstaPay')),
                  DropdownMenuItem(value: 'card', child: Text('فيزا / بطاقة')),
                ],
                onChanged: (v) => setLocal(() => method = v ?? 'cash'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim());
                if (amount == null || amount <= 0) return;
                await widget.state.recordCustomerPayment(cust.code, amount, method, noteCtrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم تسجيل سداد ${formatMoney(amount)} وترحيل الأمر لـ Helper')),
                );
              },
              child: const Text('تسجيل السداد'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final canControl = s.user?.canControl ?? false;

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          child: TabBar(
            controller: _tabs,
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(text: 'المشتريات (${s.purchases.length})'),
              Tab(text: 'الموردين (${s.suppliers.length})'),
              Tab(text: 'الآجل (${s.customers.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              // Purchases tab
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: s.purchases.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final p = s.purchases[idx];
                  final ratio = p.totalAmount > 0 ? (p.paidAmount / p.totalAmount).clamp(0.0, 1.0) : 0.0;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${p.supplierName} (#${p.purNo})',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                              _purchaseBadge(p.status),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('الإجمالي: ${formatMoney(p.totalAmount)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              Text('المتبقي: ${formatMoney(p.remaining)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: p.remaining > 0 ? AppColors.danger : AppColors.success,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor: AppColors.background,
                              color: ratio >= 1 ? AppColors.success : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'تاريخ الفاتورة: ${p.invoiceDate} • الاستحقاق: ${p.dueDate ?? '-'} • ${p.itemsCount} صنف',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Suppliers tab
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: s.suppliers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final sup = s.suppliers[idx];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.local_shipping_rounded, color: AppColors.primaryDark),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sup.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 3),
                                Text('مشتريات الشهر: ${formatMoney(sup.totalPurchasesMonth)} • ${sup.paymentTerms}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                Text('آخر فاتورة: ${sup.lastInvoiceDate ?? '-'}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('الرصيد المستحق', style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                              Text(
                                formatMoney(sup.balanceDue),
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: AppColors.danger),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Customers (Credit) tab
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: s.customers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final c = s.customers[idx];
                  final ratio = c.creditLimit > 0 ? (c.creditBalance / c.creditLimit).clamp(0.0, 1.0) : 0.0;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(c.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                              ),
                              if (c.isOverdue)
                                const StatusBadge(
                                  label: 'متأخر / تجاوز الحد',
                                  color: AppColors.danger,
                                  background: AppColors.dangerLight,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('الرصيد: ${formatMoney(c.creditBalance)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: c.isOverdue ? AppColors.danger : AppColors.info,
                                  )),
                              Text('الحد الائتماني: ${formatMoney(c.creditLimit)}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor: AppColors.background,
                              color: c.isOverdue ? AppColors.danger : AppColors.info,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('آخر سداد: ${c.lastPaymentDate ?? '-'}',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                              if (canControl && c.creditBalance > 0)
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  ),
                                  onPressed: () => _openPaymentDialog(c),
                                  icon: const Icon(Icons.payments_outlined, size: 16),
                                  label: const Text('تسجيل سداد', style: TextStyle(fontSize: 12)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _purchaseBadge(String status) {
    switch (status) {
      case 'posted':
        return const StatusBadge(label: 'مسددة', color: AppColors.success, background: AppColors.successLight);
      case 'partial':
        return const StatusBadge(label: 'سداد جزئي', color: AppColors.info, background: AppColors.infoLight);
      case 'pending_review':
        return const StatusBadge(label: 'مراجعة', color: AppColors.warning, background: AppColors.warningLight);
      default:
        return const StatusBadge(label: 'آجل/غير مسدد', color: AppColors.danger, background: AppColors.dangerLight);
    }
  }
}
