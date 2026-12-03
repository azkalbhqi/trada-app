import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../widgets/trada_widgets.dart';

class NotificationsPage extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const NotificationsPage({super.key, required this.onNavigateTab});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _portal = PortalService.instance;

  List<_AlertEntry> _alerts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _portal.getSignals(refresh: refresh).catchError((_) => <TradingSignal>[]),
        _portal
            .getAllInformation(refresh: refresh)
            .catchError((_) => <InformationItem>[]),
      ]);

      final signals = results[0] as List<TradingSignal>;
      final infos = results[1] as List<InformationItem>;

      final entries = <_AlertEntry>[
        ...signals.take(15).map(
              (s) => _AlertEntry(
                isSignal: true,
                isLong: s.isLong,
                title: '${s.type.toUpperCase()} ${s.symbol}',
                subtitle:
                    'Entry ${formatRawNumber(s.entryPrice)} • TP ${formatRawNumber(s.tpPrice)} • SL ${formatRawNumber(s.slPrice)}',
                sender: s.sender,
                createdAt: s.createdAt,
                targetTab: 3,
              ),
            ),
        ...infos.take(15).map(
              (i) => _AlertEntry(
                isSignal: false,
                isLong: true,
                title: i.title,
                subtitle: i.body,
                sender: i.sender,
                createdAt: i.createdAt,
                targetTab: 2,
              ),
            ),
      ]..sort((a, b) {
          final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        });

      if (!mounted) return;
      setState(() => _alerts = entries);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: Text('Notifications', style: AppTheme.subhead()),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () => _loadAlerts(refresh: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: AppTheme.bodySmall(AppColors.error),
                  ),
                )
              else if (_loading && _alerts.isEmpty)
                ...List.generate(
                  5,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: TradaSkeletonBox(height: 76),
                  ),
                )
              else if (_alerts.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 28,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Center(
                    child: Text(
                      'No notifications yet',
                      style: AppTheme.bodySmall(AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ..._alerts.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        widget.onNavigateTab(a.targetTab);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: (a.isSignal
                                        ? (a.isLong
                                            ? AppColors.success
                                            : AppColors.error)
                                        : AppColors.primaryHover)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                a.isSignal
                                    ? Icons.candlestick_chart_rounded
                                    : Icons.article_rounded,
                                size: 17,
                                color: a.isSignal
                                    ? (a.isLong
                                        ? AppColors.success
                                        : AppColors.error)
                                    : AppColors.primaryHover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        a.isSignal ? 'SIGNAL' : 'INFO',
                                        style: AppTheme.overline(
                                          a.isSignal
                                              ? AppColors.secondary
                                              : AppColors.primaryHover,
                                        ).copyWith(fontSize: 9.5),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          a.sender,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTheme.caption(
                                            AppColors.textMuted,
                                          ).copyWith(fontSize: 11),
                                        ),
                                      ),
                                      Text(
                                        formatRelativeDate(a.createdAt),
                                        style: AppTheme.mono(
                                          size: 10.5,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    a.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.bodySmall(
                                      AppColors.textPrimary,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    a.subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.caption(
                                      AppColors.textSecondary,
                                    ),
                                  ),
                                ],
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
        ),
      ),
    );
  }
}

class _AlertEntry {
  final bool isSignal;
  final bool isLong;
  final String title;
  final String subtitle;
  final String sender;
  final DateTime? createdAt;
  final int targetTab;

  const _AlertEntry({
    required this.isSignal,
    required this.isLong,
    required this.title,
    required this.subtitle,
    required this.sender,
    required this.createdAt,
    required this.targetTab,
  });
}

