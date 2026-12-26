import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  final AppState state;
  final void Function(int) onNavigateTab;
  final VoidCallback onOpenAlerts;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onNavigateTab,
    required this.onOpenAlerts,
  });

  @override
  Widget build(BuildContext context) {
    final d = state.dashboard;
    if (d == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final currency = d.currency;
    final variance = d.numKpi('total_variance');
    final hasVarianceAlert = variance < 0;

    return RefreshIndicator(
      onRefresh: () => state.refreshAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // Hero Daily Summary Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF0D9488)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      d.branchName,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt_rounded, color: Colors.amberAccent, size: 15),
                          const SizedBox(width: 4),
                          Text(
                            '${d.intKpi('sale_count')} فاتورة اليوم',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'صافي مبيعات اليوم',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  formatMoney(d.numKpi('net_sales'), currency),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _heroMiniStat('صافي الربح', formatMoney(d.numKpi('net_profit'), currency)),
                      _heroMiniStat('المرتجعات', formatMoney(d.numKpi('total_returns'), currency)),
                      _heroMiniStat('الملغاة', '${d.intKpi('void_count')} فاتورة'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Helper FoxPro Agent Banner
          Card(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: state.isDemoMode ? AppColors.warningLight : AppColors.accentLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.storage_rounded,
                      color: state.isDemoMode ? AppColors.warning : AppColors.accent,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.agentStatus.agentName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          d.agentStatus.lastSyncSummary,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (state.user?.canControl ?? false)
                    TextButton.icon(
                      onPressed: () async {
                        await state.requestFullSync();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم إرسال طلب مزامنة فورية لوكيل Helper')),
                        );
                      },
                      icon: const Icon(Icons.sync_rounded, size: 17),
                      label: const Text('مزامنة', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // KPI Grid (2x2)
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.24,
            children: [
              KpiTile(
                title: 'الدرج الحالي (مفتوح)',
                value: formatMoney(d.numKpi('open_drawer_cash'), currency),
                subtitle: hasVarianceAlert
                    ? 'عجز سابق: ${formatMoney(variance.abs(), currency)}'
                    : 'لا يوجد عجز مسجل',
                icon: Icons.point_of_sale_rounded,
                iconColor: hasVarianceAlert ? AppColors.danger : AppColors.primary,
                iconBg: hasVarianceAlert ? AppColors.dangerLight : AppColors.primaryLight,
                onTap: () => onNavigateTab(1),
              ),
              KpiTile(
                title: 'طلبات تنتظر اعتمادك',
                value: '${d.intKpi('pending_approvals')} طلب',
                subtitle: 'أوامر معلّقة: ${d.intKpi('pending_commands')}',
                icon: Icons.approval_rounded,
                iconColor: d.intKpi('pending_approvals') > 0 ? AppColors.warning : AppColors.accent,
                iconBg: d.intKpi('pending_approvals') > 0 ? AppColors.warningLight : AppColors.accentLight,
                onTap: () => onNavigateTab(1),
              ),
              KpiTile(
                title: 'النواقص وأصناف نفدت',
                value: '${d.intKpi('low_stock_count')} صنف',
                subtitle: 'نفد تماماً: ${d.intKpi('out_of_stock_count')}',
                icon: Icons.inventory_2_rounded,
                iconColor: AppColors.danger,
                iconBg: AppColors.dangerLight,
                onTap: () => onNavigateTab(2),
              ),
              KpiTile(
                title: 'الصلاحية (Expiry)',
                value: '${d.intKpi('expiring_count')} صنف',
                subtitle: 'منتهي بالفعل: ${d.intKpi('expired_count')}',
                icon: Icons.event_busy_rounded,
                iconColor: AppColors.warning,
                iconBg: AppColors.warningLight,
                onTap: () => onNavigateTab(2),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hourly Sales Chart
          const SectionHeader(title: 'حركة المبيعات خلال اليوم'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 18, 16, 12),
              child: SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) =>
                          const FlLine(color: AppColors.border, strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (val, _) => Text(
                            val >= 1000 ? '${(val / 1000).toStringAsFixed(0)}k' : val.toStringAsFixed(0),
                            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (idx, _) {
                            final i = idx.toInt();
                            if (i < 0 || i >= d.hourlySales.length) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                d.hourlySales[i].label,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(d.hourlySales.length, (i) {
                      final point = d.hourlySales[i];
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: point.sales,
                            width: 18,
                            color: AppColors.primary,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Accounts quick strip
          Row(
            children: [
              Expanded(
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onNavigateTab(3),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('مستحقات الموردين',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            formatMoney(d.numKpi('suppliers_due'), currency),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onNavigateTab(3),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('آجل العملاء',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            formatMoney(d.numKpi('customers_credit'), currency),
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.info,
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
          const SizedBox(height: 16),

          // Recent Alerts
          SectionHeader(
            title: 'آخر التنبيهات الهامة',
            actionLabel: 'عرض الكل (${d.intKpi('unread_alerts')})',
            onAction: onOpenAlerts,
          ),
          ...d.recentAlerts.map((a) {
            final isCrit = a.severity == 'critical';
            final color = isCrit ? AppColors.danger : AppColors.warning;
            final bg = isCrit ? AppColors.dangerLight : AppColors.warningLight;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  onTap: onOpenAlerts,
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                    child: Icon(
                      isCrit ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
                      color: color,
                      size: 21,
                    ),
                  ),
                  title: Text(
                    a.title,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    a.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: !a.isRead
                      ? Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                        )
                      : null,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _heroMiniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
