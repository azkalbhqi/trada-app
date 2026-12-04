import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../widgets/trada_widgets.dart';

class DashboardTab extends StatefulWidget {
  final AuthUser user;
  final ValueChanged<int> onNavigateTab;

  const DashboardTab({
    super.key,
    required this.user,
    required this.onNavigateTab,
  });

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final _portal = PortalService.instance;
  final _newsPageCtrl = PageController(viewportFraction: 0.88);

  List<InformationItem> _infos = [];
  List<TradingSignal> _signals = [];
  List<NewsArticle> _news = [];
  FearAndGreedData? _fearGreed;
  int _newsIndex = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _newsPageCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _portal
            .getAllInformation(refresh: refresh)
            .catchError((_) => <InformationItem>[]),
        _portal
            .getSignals(refresh: refresh)
            .catchError((_) => <TradingSignal>[]),
        _portal.getFearAndGreed(refresh: refresh).catchError((_) => null),
        _portal
            .getNews(topic: 'finance', refresh: refresh)
            .catchError((_) => <NewsArticle>[]),
      ]);

      if (!mounted) return;
      final newsList = (results[3] as List<NewsArticle>).take(10).toList();
      setState(() {
        _infos = results[0] as List<InformationItem>;
        _signals = results[1] as List<TradingSignal>;
        _fearGreed = results[2] as FearAndGreedData?;
        _news = newsList;
        _newsIndex = 0;
      });
      _hydrateNewsThumbnails(newsList);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _hydrateNewsThumbnails(List<NewsArticle> items) async {
    final missing = <int>[];
    for (var i = 0; i < items.length; i++) {
      final cover = items[i].bestCover;
      final uuid = items[i].uuid;
      if ((cover == null || cover.isEmpty) && uuid != null && uuid.isNotEmpty) {
        missing.add(i);
      }
    }
    if (missing.isEmpty) return;

    final updated = List<NewsArticle>.from(items);
    await Future.wait(
      missing.map((idx) async {
        try {
          final detail = await _portal.getNewsDetail(items[idx].uuid!);
          if (detail.bestCover != null && detail.bestCover!.isNotEmpty) {
            updated[idx] = detail;
          }
        } catch (_) {}
      }),
    );

    if (!mounted) return;
    setState(() => _news = updated);
  }

  void _openInfoSheet(InformationItem item) {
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
          initialChildSize: 0.75,
          maxChildSize: 0.94,
          minChildSize: 0.45,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  item.imageUrl ?? AppConfig.defaultInfoImage,
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Image.network(
                    AppConfig.defaultInfoImage,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${item.sender} • ${formatRelativeDate(item.createdAt)}',
                style: AppTheme.caption(AppColors.primaryHover),
              ),
              const SizedBox(height: 6),
              Text(item.title, style: AppTheme.headline()),
              const SizedBox(height: 14),
              Text(item.body, style: AppTheme.body(AppColors.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openNewsSheet(NewsArticle article) async {
    NewsArticle resolved = article;
    if (article.uuid != null && article.uuid!.isNotEmpty) {
      try {
        resolved = await _portal.getNewsDetail(article.uuid!);
      } catch (_) {}
    }
    if (!mounted) return;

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
          initialChildSize: 0.78,
          maxChildSize: 0.94,
          minChildSize: 0.45,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
              if (resolved.bestCover != null &&
                  resolved.bestCover!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    resolved.bestCover!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                resolved.bestPublisher.toUpperCase(),
                style: AppTheme.overline(AppColors.primaryHover),
              ),
              const SizedBox(height: 6),
              Text(resolved.title, style: AppTheme.headline()),
              if (resolved.authors.isNotEmpty || resolved.author != null) ...[
                const SizedBox(height: 6),
                Text(
                  resolved.authors.isNotEmpty
                      ? resolved.authors.join(', ')
                      : resolved.author!,
                  style: AppTheme.caption(AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                resolved.bestBody,
                textAlign: TextAlign.justify,
                style: AppTheme.body(AppColors.textPrimary),
              ),
              if (resolved.bestOriginalUrl != null) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(resolved.bestOriginalUrl!);
                    if (uri != null) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text('Read at ${resolved.bestPublisher}'),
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
    final activeCount = _signals
        .where(
          (s) =>
              s.status.toLowerCase() == 'active' ||
              s.status.toLowerCase() == 'running',
        )
        .length;
    final newestInfos = _infos.take(3).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadData(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text(
            'What\'s up, ${widget.user.username}!',
            style: AppTheme.headline(),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Text(_error!, style: AppTheme.bodySmall(AppColors.error)),
            ),
            const SizedBox(height: 16),
          ],

          // Finance News Carousel (10 items)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Finance News', style: AppTheme.subhead()),
              TextButton(
                onPressed: () => widget.onNavigateTab(4),
                child: Text(
                  'See all',
                  style: AppTheme.caption(AppColors.primaryHover),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading && _news.isEmpty)
            const TradaSkeletonBox(height: 195)
          else if (_news.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'No finance news available.',
                style: AppTheme.bodySmall(AppColors.textMuted),
              ),
            )
          else ...[
            SizedBox(
              height: 224,
              child: PageView.builder(
                controller: _newsPageCtrl,
                itemCount: _news.length,
                onPageChanged: (i) => setState(() => _newsIndex = i),
                itemBuilder: (_, idx) {
                  final article = _news[idx];
                  final cover = article.bestCover;
                  final thumbUrl = (cover != null && cover.isNotEmpty)
                      ? cover
                      : AppConfig.defaultInfoImage;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: InkWell(
                      onTap: () => _openNewsSheet(article),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Image.network(
                              thumbUrl,
                              height: 112,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Image.network(
                                AppConfig.defaultInfoImage,
                                height: 112,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      article.bestPublisher.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.overline(
                                        AppColors.primaryHover,
                                      ).copyWith(fontSize: 10),
                                    ),
                                    Text(
                                      article.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.bodySmall(
                                        AppColors.textPrimary,
                                      ).copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_news.length, (i) {
                final active = i == _newsIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }),
            ),
          ],
          const SizedBox(height: 22),

          // 3 Latest Information List
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Latest Information', style: AppTheme.subhead()),
              TextButton(
                onPressed: () => widget.onNavigateTab(2),
                child: Text(
                  'See all',
                  style: AppTheme.caption(AppColors.primaryHover),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading && newestInfos.isEmpty)
            ...List.generate(
              3,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: TradaSkeletonBox(height: 76),
              ),
            )
          else if (newestInfos.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'No information available.',
                style: AppTheme.bodySmall(AppColors.textMuted),
              ),
            )
          else
            ...newestInfos.map(
              (info) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => _openInfoSheet(info),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            info.imageUrl ?? AppConfig.defaultInfoImage,
                            width: 58,
                            height: 58,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Image.network(
                              AppConfig.defaultInfoImage,
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${info.sender} • ${formatRelativeDate(info.createdAt)}',
                                style: AppTheme.caption(AppColors.primaryHover)
                                    .copyWith(fontSize: 11),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                info.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.bodySmall(AppColors.textPrimary)
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),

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
        ],
      ),
    );
  }
}
