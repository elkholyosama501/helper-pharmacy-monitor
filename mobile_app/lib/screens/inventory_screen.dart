import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class InventoryScreen extends StatefulWidget {
  final AppState state;
  const InventoryScreen({super.key, required this.state});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openPriceDialog(InventoryItem item) {
    final priceCtrl = TextEditingController(text: item.salePrice.toStringAsFixed(2));
    final discCtrl = TextEditingController(text: item.discountPct.toStringAsFixed(1));
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.nameAr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('كود الصنف في Helper: ${item.itemCode}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(height: 12),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'سعر البيع الجديد (ج.م)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: discCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'نسبة الخصم (%)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final newPrice = double.tryParse(priceCtrl.text.trim());
              final newDisc = double.tryParse(discCtrl.text.trim()) ?? item.discountPct;
              if (newPrice == null || newPrice <= 0) return;
              await widget.state.updateItemPrice(item.itemCode, newPrice, newDisc, noteCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('تم جدولة تعديل سعر ${item.nameAr} لوكيل Helper')),
              );
            },
            child: const Text('حفظ وإرسال'),
          ),
        ],
      ),
    );
  }

  List<InventoryItem> _filterList(List<InventoryItem> source, String mode) {
    final q = _query.trim().toLowerCase();
    return source.where((i) {
      if (mode == 'shortages' && !i.isShortage) return false;
      if (mode == 'expiring' && i.expiryStatus == 'ok') return false;
      if (q.isEmpty) return true;
      return i.nameAr.toLowerCase().contains(q) ||
          i.nameEn.toLowerCase().contains(q) ||
          i.barcode.toLowerCase().contains(q) ||
          i.itemCode.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        if (mode == 'expiring') {
          return (a.daysToExpiry ?? 9999).compareTo(b.daysToExpiry ?? 9999);
        }
        if (mode == 'shortages') {
          return a.stockQty.compareTo(b.stockQty);
        }
        return a.nameAr.compareTo(b.nameAr);
      });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final shortagesCount = s.inventory.where((i) => i.isShortage).length;
    final expiringCount = s.inventory.where((i) => i.expiryStatus != 'ok').length;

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
              Tab(text: 'الكل (${s.inventory.length})'),
              Tab(text: 'النواقص ($shortagesCount)'),
              Tab(text: 'الصلاحية ($expiringCount)'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'ابحث باسم الصنف أو الباركود...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _buildList(_filterList(s.inventory, 'all')),
              _buildList(_filterList(s.inventory, 'shortages')),
              _buildList(_filterList(s.inventory, 'expiring')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList(List<InventoryItem> items) {
    if (items.isEmpty) {
      return const EmptyBox(icon: Icons.inventory_2_outlined, message: 'لا توجد أصناف في هذه القائمة');
    }
    final canControl = widget.state.user?.canControl ?? false;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final item = items[idx];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.nameAr,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.category} • تشغيلة ${item.batchNo}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatMoney(item.salePrice),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        if (item.discountPct > 0)
                          Text(
                            'خصم ${item.discountPct.toStringAsFixed(0)}%',
                            style: const TextStyle(fontSize: 11, color: AppColors.info, fontWeight: FontWeight.w700),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(
                      label: item.stockQty <= 0
                          ? 'نفد تماماً'
                          : 'الرصيد: ${item.stockQty.toStringAsFixed(0)} ${item.unit}',
                      color: item.stockQty <= 0
                          ? AppColors.danger
                          : (item.isShortage ? AppColors.warning : AppColors.success),
                      background: item.stockQty <= 0
                          ? AppColors.dangerLight
                          : (item.isShortage ? AppColors.warningLight : AppColors.successLight),
                    ),
                    if (item.expiryDate != null)
                      StatusBadge(
                        label: item.expiryStatus == 'expired'
                            ? 'منتهي (${item.expiryDate})'
                            : 'صلاحية: ${item.daysToExpiry ?? '-'} يوم',
                        color: item.expiryStatus == 'expired' || item.expiryStatus == 'critical'
                            ? AppColors.danger
                            : (item.expiryStatus == 'warning' ? AppColors.warning : AppColors.textSecondary),
                        background: item.expiryStatus == 'expired' || item.expiryStatus == 'critical'
                            ? AppColors.dangerLight
                            : (item.expiryStatus == 'warning' ? AppColors.warningLight : AppColors.background),
                      ),
                    if (canControl)
                      ActionChip(
                        avatar: const Icon(Icons.edit_rounded, size: 14, color: AppColors.primary),
                        label: const Text('تعديل السعر', style: TextStyle(fontSize: 11.5, color: AppColors.primary)),
                        onPressed: () => _openPriceDialog(item),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
