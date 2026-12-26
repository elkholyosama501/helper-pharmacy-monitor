import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SalesScreen extends StatefulWidget {
  final AppState state;
  const SalesScreen({super.key, required this.state});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String _invFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _showInvoiceSheet(InvoiceModel inv) async {
    InvoiceModel detailed = inv;
    try {
      detailed = await widget.state.fetchInvoiceDetail(inv.invNo);
    } catch (_) {}
    if (!mounted) return;
    final noteCtrl = TextEditingController(text: detailed.notes);
    final canControl = widget.state.user?.canControl ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'فاتورة #${detailed.invNo}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  _typeBadge(detailed.invoiceType),
                ],
              ),
              const SizedBox(height: 10),
              _kvRow('الكاشير', detailed.cashierName),
              _kvRow('العميل', detailed.customerName),
              _kvRow('طريقة الدفع', _payLabel(detailed.paymentMethod)),
              _kvRow('التاريخ والوقت', detailed.createdAt),
              _kvRow('الخصم', '${detailed.discountPct.toStringAsFixed(1)}% (${formatMoney(detailed.discountAmount)})'),
              _kvRow('الإجمالي الصافي', formatMoney(detailed.netTotal), highlight: true),
              if (detailed.items.isNotEmpty) ...[
                const Divider(height: 22),
                const Text('أصناف الفاتورة', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 8),
                ...detailed.items.map(
                  (line) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${line.itemName} × ${line.quantity.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          formatMoney(line.lineTotal),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (detailed.notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(detailed.notes, style: const TextStyle(fontSize: 12.5)),
                ),
              ],
              if (detailed.approvalStatus == 'pending' && canControl) ...[
                const Divider(height: 24),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة الاعتماد أو الرفض (اختياري)',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                        onPressed: () async {
                          await widget.state.decideInvoice(detailed.invNo, true, noteCtrl.text.trim());
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('تم اعتماد #${detailed.invNo} وإرسال الأمر إلى Helper')),
                          );
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('اعتماد'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                        onPressed: () async {
                          await widget.state.decideInvoice(detailed.invNo, false, noteCtrl.text.trim());
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('تم رفض #${detailed.invNo}')),
                          );
                        },
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('رفض'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final filtered = s.invoices.where((i) {
      if (_invFilter == 'all') return true;
      if (_invFilter == 'pending') return i.approvalStatus == 'pending';
      return i.invoiceType == _invFilter;
    }).toList();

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
              Tab(text: 'الفواتير (${s.invoices.length})'),
              Tab(text: 'الورديات والدرج (${s.shifts.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              // Invoices tab
              Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        _filterChip('all', 'الكل'),
                        const SizedBox(width: 8),
                        _filterChip('pending', 'تنتظر اعتماد (${s.pendingApprovalsCount})'),
                        const SizedBox(width: 8),
                        _filterChip('sale', 'بيع'),
                        const SizedBox(width: 8),
                        _filterChip('return', 'مرتجع'),
                        const SizedBox(width: 8),
                        _filterChip('void', 'ملغاة'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const EmptyBox(icon: Icons.receipt_long_outlined, message: 'لا توجد فواتير مطابقة')
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final inv = filtered[idx];
                              final highDisc = inv.discountPct > 15;
                              return Card(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => _showInvoiceSheet(inv),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '#${inv.invNo}',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                if (inv.approvalStatus == 'pending') ...[
                                                  const StatusBadge(
                                                    label: 'ينتظر اعتمادك',
                                                    color: AppColors.warning,
                                                    background: AppColors.warningLight,
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                if (inv.approvalStatus == 'approved') ...[
                                                  const StatusBadge(
                                                    label: 'معتمد',
                                                    color: AppColors.success,
                                                    background: AppColors.successLight,
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                _typeBadge(inv.invoiceType),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '${inv.cashierName} • ${inv.customerName}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            Text(
                                              formatMoney(inv.netTotal),
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                color: inv.invoiceType == 'void'
                                                    ? AppColors.danger
                                                    : AppColors.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '${_payLabel(inv.paymentMethod)} • ${inv.createdAt}',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            if (inv.discountPct > 0)
                                              StatusBadge(
                                                label: 'خصم ${inv.discountPct.toStringAsFixed(0)}%',
                                                color: highDisc ? AppColors.danger : AppColors.info,
                                                background: highDisc ? AppColors.dangerLight : AppColors.infoLight,
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),

              // Shifts & Drawer tab
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: s.shifts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, idx) {
                  final sh = s.shifts[idx];
                  final isOpen = sh.status == 'open';
                  final variance = sh.variance;
                  final hasShortage = variance != null && variance < 0;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sh.cashierName,
                                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    sh.shiftCode,
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                              StatusBadge(
                                label: isOpen ? 'مفتوحة الآن' : 'مُغلقة',
                                color: isOpen ? AppColors.success : AppColors.textSecondary,
                                background: isOpen ? AppColors.successLight : AppColors.background,
                                icon: isOpen ? Icons.circle : Icons.lock_outline_rounded,
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _shiftStat('رصيد البداية', formatMoney(sh.openingCash)),
                              _shiftStat('المتوقع بالدرج', formatMoney(sh.expectedCash)),
                              _shiftStat(
                                'الفعلي',
                                sh.actualCash == null ? 'قيد العمل' : formatMoney(sh.actualCash!),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _shiftStat('كاش', formatMoney(sh.cashSales)),
                              _shiftStat('فيزا', formatMoney(sh.cardSales)),
                              _shiftStat('آجل', formatMoney(sh.creditSales)),
                            ],
                          ),
                          if (variance != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: hasShortage ? AppColors.dangerLight : AppColors.successLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    hasShortage ? Icons.warning_rounded : Icons.check_circle_rounded,
                                    color: hasShortage ? AppColors.danger : AppColors.success,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    hasShortage
                                        ? 'عجز في الدرج: ${formatMoney(variance.abs())}'
                                        : 'مطابق / زيادة: ${formatMoney(variance)}',
                                    style: TextStyle(
                                      color: hasShortage ? AppColors.danger : AppColors.success,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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

  Widget _filterChip(String val, String label) => ChoiceChip(
        label: Text(label),
        selected: _invFilter == val,
        onSelected: (_) => setState(() => _invFilter = val),
      );

  Widget _typeBadge(String type) {
    switch (type) {
      case 'void':
        return const StatusBadge(label: 'ملغاة', color: AppColors.danger, background: AppColors.dangerLight);
      case 'return':
        return const StatusBadge(label: 'مرتجع', color: AppColors.warning, background: AppColors.warningLight);
      default:
        return const StatusBadge(label: 'بيع', color: AppColors.primaryDark, background: AppColors.primaryLight);
    }
  }

  String _payLabel(String m) {
    switch (m) {
      case 'card':
        return 'فيزا/بطاقة';
      case 'credit':
        return 'آجل';
      case 'mixed':
        return 'مختلط';
      default:
        return 'نقدي';
    }
  }

  Widget _kvRow(String k, String v, {bool highlight = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text(
              v,
              style: TextStyle(
                fontWeight: highlight ? FontWeight.w900 : FontWeight.w700,
                fontSize: highlight ? 16 : 13.5,
                color: highlight ? AppColors.primaryDark : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      );

  Widget _shiftStat(String label, String val) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(val, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ],
      );
}
