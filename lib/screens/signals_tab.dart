import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../utils/debouncer.dart';
import '../widgets/trada_widgets.dart';

class SignalsTab extends StatefulWidget {
  const SignalsTab({super.key});

  @override
  State<SignalsTab> createState() => _SignalsTabState();
}

class _SignalsTabState extends State<SignalsTab> {
  final _searchCtrl = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 350));

  List<TradingSignal> _allSignals = [];
  List<TradingSignal> _displayedSignals = [];
  String _selectedAdminKey = 'all';
  String _selectedAdminName = 'All Analysts';
  String _statusFilter = 'all';
  String _typeFilter = 'all';
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSignals();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSignals({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await PortalService.instance.getSignals(refresh: refresh);
      if (!mounted) return;
      setState(() {
        _allSignals = data;
        if (_selectedAdminKey == 'all') {
          _displayedSignals = data;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_AdminSummary> get _admins {
    final map = <String, _AdminSummary>{};
    for (final s in _allSignals) {
      final key =
          s.senderId != null ? 'id:${s.senderId}' : 'name:${s.sender}';
      final cur = map[key] ??
          _AdminSummary(
            key: key,
            senderId: s.senderId,
            name: s.sender,
          );
      cur.total += 1;
      final st = s.status.toLowerCase();
      if (st == 'active' || st == 'running') cur.active += 1;
      if (st == 'profit') cur.profit += 1;
      map[key] = cur;
    }
    return map.values.toList()..sort((a, b) => b.total.compareTo(a.total));
  }

  Future<void> _selectAdmin(_AdminSummary? admin) async {
    if (admin == null) {
      setState(() {
        _selectedAdminKey = 'all';
        _selectedAdminName = 'All Analysts';
        _displayedSignals = _allSignals;
      });
      return;
    }

    setState(() {
      _selectedAdminKey = admin.key;
      _selectedAdminName = admin.name;
      _loading = true;
    });

    if (admin.senderId != null) {
      try {
        final bySender =
            await PortalService.instance.getSignalsBySender(admin.senderId!);
        if (!mounted) return;
        setState(() => _displayedSignals = bySender);
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _displayedSignals = _allSignals
              .where((s) => s.senderId == admin.senderId)
              .toList();
        });
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    } else {
      setState(() {
        _displayedSignals =
            _allSignals.where((s) => s.sender == admin.name).toList();
        _loading = false;
      });
    }
  }

  List<TradingSignal> get _filteredSignals {
    final q = _query.trim().toLowerCase();
    return _displayedSignals.where((s) {
      if (_statusFilter != 'all' &&
          s.status.toLowerCase() != _statusFilter) {
        return false;
      }
      if (_typeFilter != 'all' && s.type.toLowerCase() != _typeFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchSymbol = s.symbol.toLowerCase().contains(q);
        final matchSender = s.sender.toLowerCase().contains(q);
        if (!matchSymbol && !matchSender) return false;
      }
      return true;
    }).toList();
  }

  void _resetFilters() {
    _debouncer.cancel();
    _searchCtrl.clear();
    setState(() {
      _selectedAdminKey = 'all';
      _selectedAdminName = 'All Analysts';
      _displayedSignals = _allSignals;
      _statusFilter = 'all';
      _typeFilter = 'all';
      _query = '';
    });
  }

  void _openAnalystsSheet(List<_AdminSummary> admins) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.85,
          minChildSize: 0.35,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Our Analysts', style: AppTheme.headline()),
                  Text(
                    '${admins.length}',
                    style: AppTheme.mono(
                      size: 13,
                      weight: FontWeight.w700,
                      color: AppColors.primaryHover,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _AnalystSheetTile(
                name: 'All Analysts',
                subtitle: '${_allSignals.length} signals',
                selected: _selectedAdminKey == 'all',
                onTap: () {
                  Navigator.pop(ctx);
                  _selectAdmin(null);
                },
              ),
              const SizedBox(height: 8),
              ...admins.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _AnalystSheetTile(
                    name: a.name,
                    subtitle:
                        'Total: ${a.total}  •  Live: ${a.active}  •  TP: ${a.profit}',
                    selected: _selectedAdminKey == a.key,
                    onTap: () {
                      Navigator.pop(ctx);
                      _selectAdmin(a);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSignalSheet(TradingSignal s) {
    final isLong = s.isLong;
    final rr = s.riskRewardLabel;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(s.symbol, style: AppTheme.headline()),
                  const SizedBox(width: 10),
                  _DirectionBadge(isLong: isLong, label: s.type),
                  const Spacer(),
                  if (rr != null) ...[
                    _RrBadge(rr: rr),
                    const SizedBox(width: 8),
                  ],
                  StatusBadge(status: s.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${s.sender} • ${formatRelativeDate(s.createdAt)}',
                style: AppTheme.caption(AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              _CopyLevelRow(
                label: 'ENTRY',
                value: formatRawNumber(s.entryPrice),
                color: AppColors.textPrimary,
              ),
              const SizedBox(height: 8),
              _CopyLevelRow(
                label: 'TAKE PROFIT',
                value: formatRawNumber(s.tpPrice),
                color: AppColors.success,
              ),
              const SizedBox(height: 8),
              _CopyLevelRow(
                label: 'STOP LOSS',
                value: formatRawNumber(s.slPrice),
                color: AppColors.error,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admins = _admins;
    final filtered = _filteredSignals;
    final activeCount = _allSignals.where((s) {
      final st = s.status.toLowerCase();
      return st == 'active' || st == 'running';
    }).length;
    final winCount =
        _allSignals.where((s) => s.status.toLowerCase() == 'profit').length;
    final longCount =
        _allSignals.where((s) => s.type.toLowerCase() == 'long').length;
    final longPct = _allSignals.isEmpty
        ? 0
        : ((longCount / _allSignals.length) * 100).round();

    final hasActiveFilters = _selectedAdminKey != 'all' ||
        _statusFilter != 'all' ||
        _typeFilter != 'all' ||
        _query.trim().isNotEmpty;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadSignals(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Top Sentiment / Feed Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Signal Feed', style: AppTheme.subhead()),
                          const SizedBox(width: 8),
                          Text(
                            _allSignals.isNotEmpty
                                ? formatRelativeDate(_allSignals.first.createdAt)
                                : 'Live',
                            style: AppTheme.caption(AppColors.success)
                                .copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              '$activeCount LIVE',
                              style: AppTheme.overline(AppColors.success)
                                  .copyWith(fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '$longPct% Long  •  $winCount TP',
                            style: AppTheme.caption(AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _loadSignals(refresh: true),
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: _loading
                        ? AppColors.primaryHover
                        : AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Upper Bento Row: Total Signal & Our Analysts
          Row(
            children: [
              Expanded(
                child: _BentoCard(
                  icon: Icons.candlestick_chart_rounded,
                  iconColor: AppColors.primaryHover,
                  badgeText: '$activeCount Live',
                  badgeColor: AppColors.success,
                  label: 'Total Signals',
                  value: '${_allSignals.length}',
                  selected: _selectedAdminKey == 'all',
                  onTap: () => _selectAdmin(null),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BentoCard(
                  icon: Icons.groups_rounded,
                  iconColor: AppColors.secondary,
                  badgeText: _selectedAdminKey == 'all'
                      ? 'View'
                      : _selectedAdminName,
                  badgeColor: _selectedAdminKey == 'all'
                      ? AppColors.primaryHover
                      : AppColors.secondary,
                  label: 'Our Analysts',
                  value: '${admins.length}',
                  selected: _selectedAdminKey != 'all',
                  onTap: () => _openAnalystsSheet(admins),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _selectedAdminKey == 'all'
                      ? 'Signals'
                      : 'Signals • $_selectedAdminName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.headline(),
                ),
              ),
              if (hasActiveFilters)
                TextButton(
                  onPressed: _resetFilters,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    'View All',
                    style: AppTheme.caption(AppColors.success),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Full-Width Side Segmented Pill (All / Long / Short)
          _FullSideSegmentedBar(
            value: _typeFilter,
            onChanged: (v) => setState(() => _typeFilter = v),
          ),
          const SizedBox(height: 10),

          // Search + Status Pills
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => _debouncer.run(() {
              if (mounted) setState(() => _query = v);
            }),
            style: AppTheme.bodySmall(AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search symbol or analyst...',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
              suffixIcon: (_query.isNotEmpty || _searchCtrl.text.isNotEmpty)
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16),
                      onPressed: () {
                        _debouncer.cancel();
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final status in [
                  'all',
                  'active',
                  'running',
                  'profit',
                  'loss',
                  'cancelled'
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _StatusPill(
                      label: status == 'all' ? 'ALL' : status.toUpperCase(),
                      selected: _statusFilter == status,
                      color: _statusColor(status),
                      onTap: () => setState(() => _statusFilter = status),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Feed Content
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
          else if (_loading && _allSignals.isEmpty)
            ...List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: TradaSkeletonBox(height: 92),
              ),
            )
          else if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.candlestick_chart_rounded,
                    size: 28,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No signals found',
                    style: AppTheme.bodySmall(AppColors.textSecondary),
                  ),
                  if (hasActiveFilters) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _resetFilters,
                      child: Text(
                        'Reset filters',
                        style: AppTheme.caption(AppColors.primaryHover),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            ...filtered.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SignalRowTile(
                  signal: s,
                  onTap: () => _openSignalSheet(s),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
      case 'running':
        return AppColors.secondary;
      case 'profit':
        return AppColors.success;
      case 'loss':
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.primaryHover;
    }
  }
}

class _AdminSummary {
  final String key;
  final String? senderId;
  final String name;
  int total = 0;
  int active = 0;
  int profit = 0;

  _AdminSummary({
    required this.key,
    required this.senderId,
    required this.name,
  });
}

class _BentoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String badgeText;
  final Color badgeColor;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _BentoCard({
    required this.icon,
    required this.iconColor,
    required this.badgeText,
    required this.badgeColor,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.overline(badgeColor).copyWith(
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              label,
              style: AppTheme.caption(AppColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTheme.headline().copyWith(fontSize: 22),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullSideSegmentedBar extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _FullSideSegmentedBar({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(child: _item('all', 'All', AppColors.primary)),
          Expanded(child: _item('long', 'Long', AppColors.success)),
          Expanded(child: _item('short', 'Short', AppColors.error)),
        ],
      ),
    );
  }

  Widget _item(String key, String label, Color activeColor) {
    final selected = value == key;
    return GestureDetector(
      onTap: () => onChanged(key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: AppTheme.caption(
            selected ? Colors.white : AppColors.textSecondary,
          ).copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _AnalystSheetTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _AnalystSheetTile({
    required this.name,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : AppColors.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Text(
                initial,
                style: AppTheme.subhead(
                  selected ? AppColors.textPrimary : AppColors.textSecondary,
                ).copyWith(fontSize: 14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTheme.bodySmall(AppColors.textPrimary)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTheme.mono(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppColors.primaryHover,
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : AppColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? color : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTheme.overline(
            selected ? color : AppColors.textMuted,
          ).copyWith(fontSize: 10),
        ),
      ),
    );
  }
}

class _SignalRowTile extends StatelessWidget {
  final TradingSignal signal;
  final VoidCallback onTap;

  const _SignalRowTile({required this.signal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isLong = signal.isLong;
    final rr = signal.riskRewardLabel;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Meta Line + Badges
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${signal.sender} • ${formatRelativeDate(signal.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption(AppColors.success)
                        .copyWith(fontSize: 11),
                  ),
                ),
                _DirectionBadge(isLong: isLong, label: signal.type),
                const SizedBox(width: 6),
                StatusBadge(status: signal.status),
              ],
            ),
            const SizedBox(height: 6),

            // Symbol + Entry Price
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          signal.symbol,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.headline().copyWith(fontSize: 18),
                        ),
                      ),
                      if (rr != null) ...[
                        const SizedBox(width: 8),
                        _RrBadge(rr: rr),
                      ],
                    ],
                  ),
                ),
                Text(
                  formatRawNumber(signal.entryPrice),
                  style: AppTheme.mono(
                    size: 15,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // TP / SL compact line
            Row(
              children: [
                Text(
                  'TP ',
                  style: AppTheme.overline(AppColors.textMuted)
                      .copyWith(fontSize: 9.5),
                ),
                Text(
                  formatRawNumber(signal.tpPrice),
                  style: AppTheme.mono(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'SL ',
                  style: AppTheme.overline(AppColors.textMuted)
                      .copyWith(fontSize: 9.5),
                ),
                Text(
                  formatRawNumber(signal.slPrice),
                  style: AppTheme.mono(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectionBadge extends StatelessWidget {
  final bool isLong;
  final String label;

  const _DirectionBadge({required this.isLong, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = isLong ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLong ? Icons.north_east_rounded : Icons.south_east_rounded,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            label.toUpperCase(),
            style: AppTheme.overline(color).copyWith(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

class _RrBadge extends StatelessWidget {
  final String rr;

  const _RrBadge({required this.rr});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        '1:$rr',
        style: AppTheme.mono(
          size: 10.5,
          weight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _CopyLevelRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CopyLevelRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label copied: $value'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: AppTheme.overline(AppColors.textMuted).copyWith(
                fontSize: 10,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: AppTheme.mono(
                size: 14,
                weight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.copy_rounded,
              size: 14,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
