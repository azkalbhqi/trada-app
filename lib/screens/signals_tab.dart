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
  bool _showHistory = false;
  String _statusFilter = 'all';
  String _typeFilter = 'all';
  String _query = '';
  bool _loading = true;
  String? _error;

  bool _isLiveStatus(String status) {
    final st = status.toLowerCase();
    return st == 'active' || st == 'running';
  }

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
      final isLive = _isLiveStatus(s.status);
      if (_showHistory ? isLive : !isLive) {
        return false;
      }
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

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadSignals(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Single Header: Signal Feeder
          Text('Signal Feeder', style: AppTheme.headline()),
          const SizedBox(height: 4),
          Text(
            'Curated trade setups from our analysts.',
            style: AppTheme.caption(AppColors.textSecondary),
          ),
          const SizedBox(height: 14),

          // Simplified non-boxy Our Analysts selector
          InkWell(
            onTap: () => _openAnalystsSheet(admins),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.groups_rounded,
                    size: 18,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Our Analysts',
                    style: AppTheme.bodySmall(AppColors.textPrimary).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _selectedAdminKey == 'all'
                        ? '${admins.length} analysts'
                        : _selectedAdminName,
                    style: AppTheme.caption(
                      _selectedAdminKey == 'all'
                          ? AppColors.textMuted
                          : AppColors.primaryHover,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          Divider(
            height: 1,
            thickness: 0.7,
            color: AppColors.border.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 12),

          // Dropdown (All / Long / Short) on Left + History Toggle on Right
          Row(
            children: [
              PopupMenuButton<String>(
                initialValue: _typeFilter,
                color: AppColors.surfaceElevated,
                onSelected: (v) => setState(() => _typeFilter = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'all', child: Text('All')),
                  PopupMenuItem(value: 'long', child: Text('Long')),
                  PopupMenuItem(value: 'short', child: Text('Short')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _typeFilter == 'all'
                            ? 'All'
                            : (_typeFilter == 'long' ? 'Long' : 'Short'),
                        style: AppTheme.caption(AppColors.textPrimary).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => setState(() {
                  _showHistory = !_showHistory;
                  _statusFilter = 'all';
                }),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _showHistory
                        ? AppColors.primary.withValues(alpha: 0.16)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _showHistory
                          ? AppColors.primary.withValues(alpha: 0.5)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 15,
                        color: _showHistory
                            ? AppColors.primaryHover
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'History',
                        style: AppTheme.caption(
                          _showHistory
                              ? AppColors.primaryHover
                              : AppColors.textSecondary,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Search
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
          if (_showHistory) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 30,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final status in ['all', 'profit', 'loss', 'cancelled'])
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
          ],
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
                  if (_selectedAdminKey != 'all' ||
                      _statusFilter != 'all' ||
                      _typeFilter != 'all' ||
                      _query.trim().isNotEmpty) ...[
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
          else ...[
            for (var i = 0; i < filtered.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 0.7,
                  color: AppColors.border.withValues(alpha: 0.55),
                ),
              _SignalRowTile(
                signal: filtered[i],
                onTap: () => _openSignalSheet(filtered[i]),
              ),
            ],
          ],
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
    final st = signal.status.toLowerCase();
    final isLive = st == 'active' || st == 'running';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 14),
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
                if (!isLive) ...[
                  const SizedBox(width: 6),
                  StatusBadge(status: signal.status),
                ],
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
