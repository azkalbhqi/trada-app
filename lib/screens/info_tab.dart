import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../utils/debouncer.dart';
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
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 350));

  List<InformationItem> _infos = [];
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
    _debouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final infos = await _portal.getAllInformation(refresh: refresh);

      if (!mounted) return;
      setState(() {
        _infos = infos;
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
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadData(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Briefings Header + Refresh
          Row(
            children: [
              Expanded(
                child: Text(
                  'Information',
                  style: AppTheme.headline(),
                ),
              ),
              IconButton(
                onPressed: () => _loadData(refresh: true),
                icon: Icon(
                  Icons.refresh_rounded,
                  color: _loading
                      ? AppColors.primaryHover
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => _debouncer.run(() {
              if (mounted) setState(() => _query = v);
            }),
            style: AppTheme.bodySmall(AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search briefings...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
              suffixIcon: (_query.isNotEmpty || _searchCtrl.text.isNotEmpty)
                  ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () {
                        _debouncer.cancel();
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
