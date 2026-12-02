import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../widgets/trada_widgets.dart';

class SignalsTab extends StatefulWidget {
  const SignalsTab({super.key});

  @override
  State<SignalsTab> createState() => _SignalsTabState();
}

class _SignalsTabState extends State<SignalsTab> {
  final _searchCtrl = TextEditingController();

  List<TradingSignal> _allSignals = [];
  List<TradingSignal> _displayedSignals = [];
  String _selectedAdminKey = 'all';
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
      if (s.status.toLowerCase() == 'active' ||
          s.status.toLowerCase() == 'running') {
        cur.active += 1;
      }
      if (s.status.toLowerCase() == 'profit') {
        cur.profit += 1;
      }
      map[key] = cur;
    }
    final list = map.values.toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return list;
  }

  Future<void> _selectAdmin(_AdminSummary? admin) async {
    if (admin == null) {
      setState(() {
        _selectedAdminKey = 'all';
        _displayedSignals = _allSignals;
      });
      return;
    }

    setState(() {
      _selectedAdminKey = admin.key;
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
          Row(
            children: [
              Expanded(
                child: Text('Trading Signals', style: AppTheme.headline()),
              ),
              IconButton(
                onPressed: () => _loadSignals(refresh: true),
                icon: Icon(
                  Icons.refresh_rounded,
                  color: _loading
                      ? AppColors.primaryHover
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const JustifiedBodyText(
            'Inspect real-time trade setups published by TRADA analysts, complete with entry levels, take-profit targets, stop-loss boundaries, and risk-to-reward ratios.',
          ),
          const SizedBox(height: 14),

          // Signal Analysts Horizontal Strip
          Text(
            'SIGNAL ANALYSTS (${admins.length})',
            style: AppTheme.overline(AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 74,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _AnalystCard(
                  name: 'All Analysts',
                  subtitle: 'Total: ${_allSignals.length} signals',
                  selected: _selectedAdminKey == 'all',
                  onTap: () => _selectAdmin(null),
                ),
                ...admins.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: _AnalystCard(
                      name: a.name,
                      subtitle:
                          'T:${a.total}  A:${a.active}  W:${a.profit}',
                      selected: _selectedAdminKey == a.key,
                      onTap: () => _selectAdmin(a),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Search + Filters
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: AppTheme.bodySmall(AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Filter by ticker (BTC, XAU...) or analyst...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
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
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status.toUpperCase()),
                      selected: _statusFilter == status,
                      onSelected: (_) =>
                          setState(() => _statusFilter = status),
                      backgroundColor: AppColors.surface,
                      selectedColor: AppColors.primary.withValues(alpha: 0.2),
                      side: BorderSide(
                        color: _statusFilter == status
                            ? AppColors.primary
                            : AppColors.borderStrong,
                      ),
                      labelStyle: AppTheme.overline(
                        _statusFilter == status
                            ? AppColors.primaryHover
                            : AppColors.textSecondary,
                      ).copyWith(fontSize: 10),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final dir in ['all', 'long', 'short'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(dir == 'all' ? 'ALL SIDES' : dir.toUpperCase()),
                    selected: _typeFilter == dir,
                    onSelected: (_) => setState(() => _typeFilter = dir),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primary.withValues(alpha: 0.2),
                    side: BorderSide(
                      color: _typeFilter == dir
                          ? AppColors.primary
                          : AppColors.borderStrong,
                    ),
                    labelStyle: AppTheme.overline(
                      _typeFilter == dir
                          ? AppColors.primaryHover
                          : AppColors.textSecondary,
                    ).copyWith(fontSize: 10),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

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
              child: JustifiedBodyText(
                _error!,
                style: AppTheme.bodySmall(AppColors.error),
              ),
            )
          else if (_loading && _allSignals.isEmpty)
            ...List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: TradaSkeletonBox(height: 145),
              ),
            )
          else if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const JustifiedBodyText(
                'No trading signals match the active analyst or status filter. Clear your filters or pull down to refresh the live feed.',
              ),
            )
          else
            ...filtered.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SignalCard(signal: s),
              ),
            ),
        ],
      ),
    );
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

class _AnalystCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _AnalystCard({
    required this.name,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 170,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.15)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
          boxShadow: selected ? AppShadows.subtleGlow : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.bodySmall(AppColors.textPrimary)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(size: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
