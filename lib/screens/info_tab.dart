import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../widgets/trada_widgets.dart';

class InfoTab extends StatefulWidget {
  final AuthUser user;
  final ValueChanged<int> onNavigateTab;

  const InfoTab({
    super.key,
    required this.user,
    required this.onNavigateTab,
  });

  @override
  State<InfoTab> createState() => _InfoTabState();
}

class _InfoTabState extends State<InfoTab> {
  final _portal = PortalService.instance;
  final _searchCtrl = TextEditingController();

  List<InformationItem> _infos = [];
  List<TradingSignal> _signals = [];
  FearAndGreedData? _fearGreed;
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _portal.getAllInformation(refresh: refresh).catchError((e) {
          throw e;
        }),
        _portal.getSignals(refresh: refresh).catchError((_) => <TradingSignal>[]),
        _portal.getFearAndGreed(refresh: refresh).catchError((_) => null),
      ]);

      if (!mounted) return;
      setState(() {
        _infos = results[0] as List<InformationItem>;
        _signals = results[1] as List<TradingSignal>;
        _fearGreed = results[2] as FearAndGreedData?;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<InformationItem> get _filteredInfos {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _infos;
    return _infos.where((item) {
      return item.title.toLowerCase().contains(q) ||
          item.body.toLowerCase().contains(q) ||
          item.sender.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _signals
        .where((s) =>
            s.status.toLowerCase() == 'active' ||
            s.status.toLowerCase() == 'running')
        .length;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadData(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.subtleGlow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.secondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'LIVE MARKET INTELLIGENCE',
                            style: AppTheme.overline(AppColors.primaryHover)
                                .copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => _loadData(refresh: true),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: _loading
                            ? AppColors.primaryHover
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Welcome back, ${widget.user.username}',
                  style: AppTheme.headline(),
                ),
                const SizedBox(height: 8),
                const JustifiedBodyText(
                  'Read curated market intelligence briefings, macroeconomic updates, and verified trading insights directly from TRADA analysts in one focused dark-mode terminal.',
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => widget.onNavigateTab(0),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.bar_chart_rounded, size: 16),
                        label: Text(
                          'Markets',
                          style: AppTheme.caption(AppColors.textPrimary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => widget.onNavigateTab(1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryHover,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.trending_up_rounded, size: 16),
                        label: Text(
                          'Signals ($activeCount)',
                          style: AppTheme.caption(AppColors.primaryHover),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Fear & Greed Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'CRYPTO FEAR & GREED',
                      style: AppTheme.overline(AppColors.textMuted),
                    ),
                    const Icon(
                      Icons.speed_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FearGreedGaugeWidget(data: _fearGreed),
                const SizedBox(height: 12),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Active Signals: $activeCount',
                      style: AppTheme.mono(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      'Briefings: ${_infos.length}',
                      style: AppTheme.mono(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Briefings Header + Search
          Text(
            'Market Information',
            style: AppTheme.headline(),
          ),
          const SizedBox(height: 6),
          const JustifiedBodyText(
            'Curated analyst briefings, macro updates, and structured alpha reports published for TRADA portal members.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: AppTheme.bodySmall(AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search briefings by title, content, or analyst...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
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
          else if (_loading && _infos.isEmpty)
            ...List.generate(
              3,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: TradaSkeletonBox(height: 180),
              ),
            )
          else if (_filteredInfos.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const JustifiedBodyText(
                'No market information briefings matched your search criteria. Pull down to refresh and fetch the latest analyst publications.',
              ),
            )
          else
            ..._filteredInfos.map(
              (info) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _InfoCard(
                  info: info,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InformationDetailScreen(infoId: info.id),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final InformationItem info;
  final VoidCallback onTap;

  const _InfoCard({required this.info, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cover = (info.imageUrl != null && info.imageUrl!.isNotEmpty)
        ? info.imageUrl!
        : AppConfig.defaultInfoImage;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 8.5,
              child: Image.network(
                cover,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.background,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.textMuted,
                    size: 32,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 13,
                            color: AppColors.primaryHover,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            info.sender,
                            style: AppTheme.caption(AppColors.primaryHover),
                          ),
                        ],
                      ),
                      Text(
                        formatRelativeDate(info.createdAt),
                        style: AppTheme.mono(
                          size: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    info.title,
                    style: AppTheme.subhead(AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  JustifiedBodyText(
                    info.body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodySmall(AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Read full briefing',
                        style: AppTheme.caption(AppColors.primaryHover),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: AppColors.primaryHover,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InformationDetailScreen extends StatefulWidget {
  final int infoId;

  const InformationDetailScreen({super.key, required this.infoId});

  @override
  State<InformationDetailScreen> createState() =>
      _InformationDetailScreenState();
}

class _InformationDetailScreenState extends State<InformationDetailScreen> {
  InformationItem? _info;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final item = await PortalService.instance.getInformationDetail(widget.infoId);
      if (!mounted) return;
      setState(() => _info = item);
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
        title: Text('Briefing #${widget.infoId}', style: AppTheme.subhead()),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null || _info == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: JustifiedBodyText(
                      _error ?? 'Briefing not found.',
                      style: AppTheme.body(AppColors.error),
                    ),
                  ),
                )
              : _buildArticle(_info!),
    );
  }

  Widget _buildArticle(InformationItem info) {
    final cover = (info.imageUrl != null && info.imageUrl!.isNotEmpty)
        ? info.imageUrl!
        : AppConfig.defaultInfoImage;

    final hasStructured =
        RegExp(r'\n\n(?:Possibility|Suggestion): ').hasMatch(info.body);
    final sections = hasStructured
        ? info.body.split(RegExp(r'\n\n(?:Possibility|Suggestion): '))
        : <String>[info.body];
    final alpha = sections[0].replaceFirst(RegExp(r'^Global Alpha: '), '').trim();
    final possibility = sections.length > 1 ? sections[1].trim() : '';
    final suggestion = sections.length > 2 ? sections[2].trim() : '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.subtleGlow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  cover,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.background,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          info.sender,
                          style: AppTheme.caption(AppColors.primaryHover),
                        ),
                        Text(
                          formatRelativeDate(info.createdAt),
                          style: AppTheme.mono(
                            size: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      info.title,
                      style: AppTheme.headline(),
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: AppColors.border),
                    const SizedBox(height: 16),
                    if (hasStructured) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            size: 16,
                            color: AppColors.primaryHover,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'GLOBAL ALPHA ANALYSIS',
                            style: AppTheme.overline(AppColors.primaryHover),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      JustifiedBodyText(
                        alpha,
                        style: AppTheme.body(AppColors.textPrimary),
                      ),
                      if (possibility.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _StructuredSectionBox(
                          icon: Icons.memory_rounded,
                          label: 'POSSIBILITY',
                          accent: AppColors.warning,
                          text: possibility,
                        ),
                      ],
                      if (suggestion.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _StructuredSectionBox(
                          icon: Icons.lightbulb_outline_rounded,
                          label: 'SUGGESTION',
                          accent: AppColors.success,
                          text: suggestion,
                        ),
                      ],
                    ] else
                      JustifiedBodyText(
                        alpha,
                        style: AppTheme.body(AppColors.textPrimary),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StructuredSectionBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final String text;

  const _StructuredSectionBox({
    required this.icon,
    required this.label,
    required this.accent,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 6),
              Text(label, style: AppTheme.overline(accent)),
            ],
          ),
          const SizedBox(height: 8),
          JustifiedBodyText(
            text,
            style: AppTheme.body(AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
