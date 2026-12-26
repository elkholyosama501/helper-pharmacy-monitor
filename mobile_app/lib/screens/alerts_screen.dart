import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AlertsScreen extends StatefulWidget {
  final AppState state;
  const AlertsScreen({super.key, required this.state});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final s = widget.state;
        final list = s.alerts.where((a) {
          if (_filter == 'all') return true;
          if (_filter == 'unread') return !a.isRead;
          return a.severity == _filter;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('مركز التنبيهات الفورية'),
            actions: [
              if (s.unreadAlertsCount > 0)
                TextButton.icon(
                  onPressed: () => s.markAllAlertsRead(),
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: const Text('قراءة الكل'),
                ),
            ],
          ),
          body: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    _chip('all', 'الكل (${s.alerts.length})'),
                    const SizedBox(width: 8),
                    _chip('unread', 'غير مقروءة (${s.unreadAlertsCount})'),
                    const SizedBox(width: 8),
                    _chip('critical', 'حرجة'),
                    const SizedBox(width: 8),
                    _chip('warning', 'تحذيرات'),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyBox(
                        icon: Icons.notifications_off_outlined,
                        message: 'لا توجد تنبيهات في هذا التصنيف حالياً',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final a = list[idx];
                          final isCrit = a.severity == 'critical';
                          final isWarn = a.severity == 'warning';
                          final color = isCrit
                              ? AppColors.danger
                              : (isWarn ? AppColors.warning : AppColors.info);
                          final bg = isCrit
                              ? AppColors.dangerLight
                              : (isWarn ? AppColors.warningLight : AppColors.infoLight);

                          return Card(
                            color: a.isRead ? AppColors.surface : bg.withValues(alpha: 0.25),
                            child: ListTile(
                              onTap: a.isRead ? null : () => s.markAlertRead(a.id),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  isCrit
                                      ? Icons.gpp_bad_rounded
                                      : Icons.warning_amber_rounded,
                                  color: color,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      a.title,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (!a.isRead)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                                    ),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    a.message,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    a.createdAt,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(String value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}
