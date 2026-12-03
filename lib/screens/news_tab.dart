import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../utils/debouncer.dart';
import '../widgets/trada_widgets.dart';

class NewsTab extends StatefulWidget {
  const NewsTab({super.key});

  @override
  State<NewsTab> createState() => _NewsTabState();
}

class _NewsTabState extends State<NewsTab> {
  static const _topics = [
    (key: 'finance', label: 'Finance'),
    (key: 'economy', label: 'Economy'),
    (key: 'digital currencies', label: 'Crypto & Digital'),
    (key: 'markets', label: 'Markets'),
    (key: 'technology', label: 'Tech'),
  ];

  final _searchCtrl = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 400));
  String _topic = 'finance';
  String _submittedSearch = '';
  String _localQuery = '';
  List<NewsArticle> _articles = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNews();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNews({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await PortalService.instance.getNews(
        topic: _topic,
        inTitle: _submittedSearch,
        refresh: refresh,
      );
      if (!mounted) return;
      setState(() => _articles = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<NewsArticle> get _filteredArticles {
    final q = _localQuery.trim().toLowerCase();
    if (q.isEmpty) return _articles;
    return _articles.where((a) {
      return a.title.toLowerCase().contains(q) ||
          a.bestSummary.toLowerCase().contains(q) ||
          a.bestPublisher.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredArticles;

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadNews(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('News', style: AppTheme.headline()),
              ),
              IconButton(
                onPressed: () => _loadNews(refresh: true),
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
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _topics.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final t = _topics[idx];
                final active = t.key == _topic;
                return ChoiceChip(
                  label: Text(t.label),
                  selected: active,
                  onSelected: (_) {
                    setState(() => _topic = t.key);
                    _loadNews();
                  },
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  side: BorderSide(
                    color: active ? AppColors.primary : AppColors.borderStrong,
                  ),
                  labelStyle: AppTheme.caption(
                    active ? AppColors.primaryHover : AppColors.textSecondary,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) {
                    _debouncer.run(() {
                      if (!mounted) return;
                      setState(() {
                        _localQuery = v;
                        _submittedSearch = v;
                      });
                      _loadNews();
                    });
                  },
                  onSubmitted: (v) {
                    _debouncer.cancel();
                    setState(() {
                      _localQuery = v;
                      _submittedSearch = v;
                    });
                    _loadNews();
                  },
                  style: AppTheme.bodySmall(AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Search headlines or publisher...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    suffixIcon: (_localQuery.isNotEmpty || _searchCtrl.text.isNotEmpty)
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 16),
                            onPressed: () {
                              _debouncer.cancel();
                              _searchCtrl.clear();
                              setState(() {
                                _localQuery = '';
                                _submittedSearch = '';
                              });
                              _loadNews();
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  setState(() => _submittedSearch = _searchCtrl.text);
                  _loadNews();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceElevated,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text('Search', style: AppTheme.caption(AppColors.textPrimary)),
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
          else if (_loading && _articles.isEmpty)
            ...List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: TradaSkeletonBox(height: 170),
              ),
            )
          else if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const JustifiedBodyText(
                'No financial news articles matched your topic or search query. Try switching topics or pulling down to refresh the wire.',
              ),
            )
          else
            ...items.map(
              (article) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _NewsCard(
                  article: article,
                  onTap: () => _openArticle(article),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openArticle(NewsArticle article) async {
    if (article.uuid != null && article.uuid!.isNotEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => NewsDetailScreen(
            uuid: article.uuid!,
            fallbackArticle: article,
          ),
        ),
      );
      return;
    }

    final rawUrl = article.bestOriginalUrl;
    if (rawUrl != null && rawUrl.isNotEmpty) {
      await launchUrl(Uri.parse(rawUrl), mode: LaunchMode.externalApplication);
    }
  }
}

class _NewsCard extends StatelessWidget {
  final NewsArticle article;
  final VoidCallback onTap;

  const _NewsCard({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cover = article.bestCover;
    final summary = article.bestSummary;
    final published = DateTime.tryParse(article.publishedAt ?? '');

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
            if (cover != null && cover.isNotEmpty)
              AspectRatio(
                aspectRatio: 16 / 8.5,
                child: Image.network(
                  cover,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
                      Expanded(
                        child: Text(
                          article.bestPublisher.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.overline(AppColors.primaryHover),
                        ),
                      ),
                      if (published != null)
                        Text(
                          formatRelativeDate(published),
                          style: AppTheme.mono(
                            size: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.title,
                    style: AppTheme.subhead(AppColors.textPrimary),
                  ),
                  if (summary.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    JustifiedBodyText(
                      summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.bodySmall(AppColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Read article',
                        style: AppTheme.caption(AppColors.primaryHover),
                      ),
                      const Icon(
                        Icons.north_east_rounded,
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

class NewsDetailScreen extends StatefulWidget {
  final String uuid;
  final NewsArticle? fallbackArticle;

  const NewsDetailScreen({
    super.key,
    required this.uuid,
    this.fallbackArticle,
  });

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  NewsArticle? _article;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _article = widget.fallbackArticle;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final fetched = await PortalService.instance.getNewsDetail(widget.uuid);
      if (!mounted) return;
      setState(() {
        _article = fetched;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_article == null) _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final article = _article;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('News Article', style: AppTheme.subhead()),
      ),
      body: _loading && article == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : article == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: JustifiedBodyText(
                      _error ?? 'Article not found.',
                      style: AppTheme.body(AppColors.error),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (article.bestCover != null &&
                              article.bestCover!.isNotEmpty)
                            AspectRatio(
                              aspectRatio: 16 / 9,
                              child: Image.network(
                                article.bestCover!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        article.bestPublisher,
                                        style: AppTheme.overline(
                                          AppColors.primaryHover,
                                        ),
                                      ),
                                    ),
                                    if (article.authors.isNotEmpty ||
                                        article.author != null)
                                      Text(
                                        article.authors.isNotEmpty
                                            ? article.authors.join(', ')
                                            : article.author!,
                                        style: AppTheme.caption(
                                          AppColors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  article.title,
                                  style: AppTheme.headline(),
                                ),
                                const SizedBox(height: 16),
                                const Divider(color: AppColors.border),
                                const SizedBox(height: 16),
                                JustifiedBodyText(
                                  article.bestBody,
                                  style: AppTheme.body(AppColors.textPrimary),
                                ),
                                if (article.bestOriginalUrl != null &&
                                    article.bestOriginalUrl!.isNotEmpty) ...[
                                  const SizedBox(height: 20),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: () => launchUrl(
                                        Uri.parse(article.bestOriginalUrl!),
                                        mode: LaunchMode.externalApplication,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primaryHover,
                                        side: const BorderSide(
                                          color: AppColors.primary,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.open_in_new_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Open Original Source'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
