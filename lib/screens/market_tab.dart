import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../utils/debouncer.dart';
import '../widgets/trada_widgets.dart';

class MarketTab extends StatefulWidget {
  const MarketTab({super.key});

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  static const _categories = [
    (key: 'index-commodity', label: 'Index & Gold'),
    (key: 'us-stocks', label: 'US Stocks'),
    (key: 'indo-stocks', label: 'Indo Stocks'),
    (key: 'us-treasury', label: 'US Treasury'),
    (key: 'crypto', label: 'Crypto'),
  ];

  final _searchCtrl = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 350));

  List<MarketModuleData> _modules = [];
  bool _loading = true;
  String? _error;

  String _query = '';
  bool _searching = false;
  String? _searchError;
  List<MarketSearchResult> _searchResults = [];
  String? _fetchingSymbol;
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadMarkets();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _debouncer.cancel();
      _searchSeq++;
      setState(() {
        _query = '';
        _searching = false;
        _searchError = null;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _query = value;
      _searching = true;
      _searchError = null;
    });

    _debouncer.run(() async {
      final seq = ++_searchSeq;
      try {
        final results = await PortalService.instance.searchMarket(
          query: trimmed,
          limit: 15,
        );
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _searchResults = results;
          _searching = false;
        });
      } catch (e) {
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _searchError = e.toString();
          _searching = false;
        });
      }
    });
  }

  Future<void> _openSearchResult(MarketSearchResult item) async {
    if (_fetchingSymbol != null) return;
    setState(() => _fetchingSymbol = item.yahooSymbol);
    try {
      final quote = await PortalService.instance.getMarketQuote(
        symbol: item.yahooSymbol,
        ticker: item.ticker,
        name: item.name,
        icon: item.icon,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuoteDetailScreen(quote: quote),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load quote: $e')),
      );
    } finally {
      if (mounted) setState(() => _fetchingSymbol = null);
    }
  }

  Future<void> _loadMarkets({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await PortalService.instance.getMarketOverview(
        limit: 12,
        refresh: refresh,
      );
      if (!mounted) return;
      setState(() => _modules = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openCategory(String moduleKey, String label, {MarketModuleData? initial}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarketCategoryPage(
          moduleKey: moduleKey,
          title: label,
          initialData: initial,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () => _loadMarkets(refresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text('Market', style: AppTheme.headline()),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final cat = _categories[idx];
                MarketModuleData? existing;
                for (final m in _modules) {
                  if (m.module == cat.key) {
                    existing = m;
                    break;
                  }
                }
                return ActionChip(
                  label: Text(cat.label),
                  onPressed: () =>
                      _openCategory(cat.key, cat.label, initial: existing),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.borderStrong),
                  labelStyle: AppTheme.caption(AppColors.textSecondary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            style: AppTheme.bodySmall(AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search any ticker or company (AAPL, BBCA, ^GSPC)...',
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
                        _searchCtrl.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          if (_query.trim().isNotEmpty) ...[
            if (_searching)
              ...List.generate(
                3,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: TradaSkeletonBox(height: 62),
                ),
              )
            else if (_searchError != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _searchError!,
                  style: AppTheme.bodySmall(AppColors.error),
                ),
              )
            else if (_searchResults.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No matching symbols found for "${_query.trim()}".',
                    style: AppTheme.bodySmall(AppColors.textMuted),
                  ),
                ),
              )
            else
              ..._searchResults.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _SearchResultTile(
                    item: item,
                    loading: _fetchingSymbol == item.yahooSymbol,
                    onTap: () => _openSearchResult(item),
                  ),
                ),
              ),
          ] else if (_error != null)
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
          else if (_loading && _modules.isEmpty)
            ...List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: TradaSkeletonBox(height: 110),
              ),
            )
          else
            ..._modules.map(
              (mod) => _ModulePreviewSection(
                mod: mod,
                onSeeMore: () => _openCategory(
                  mod.module,
                  mod.label,
                  initial: mod,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModulePreviewSection extends StatelessWidget {
  final MarketModuleData mod;
  final VoidCallback onSeeMore;

  const _ModulePreviewSection({
    required this.mod,
    required this.onSeeMore,
  });

  @override
  Widget build(BuildContext context) {
    final previewQuotes = mod.prices.take(2).toList();
    final previewListings =
        previewQuotes.isEmpty ? mod.listings.take(2).toList() : const <CryptoListing>[];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        mod.label,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.subhead(),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '(${mod.prices.isNotEmpty ? mod.prices.length : mod.listings.length})',
                      style: AppTheme.mono(size: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onSeeMore,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'See more',
                      style: AppTheme.caption(AppColors.primaryHover),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: AppColors.primaryHover,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (previewQuotes.isNotEmpty)
            _QuoteList(quotes: previewQuotes)
          else if (previewListings.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: previewListings
                    .map((coin) => _ListingRow(coin: coin))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class MarketCategoryPage extends StatefulWidget {
  final String moduleKey;
  final String title;
  final MarketModuleData? initialData;

  const MarketCategoryPage({
    super.key,
    required this.moduleKey,
    required this.title,
    this.initialData,
  });

  @override
  State<MarketCategoryPage> createState() => _MarketCategoryPageState();
}

class _MarketCategoryPageState extends State<MarketCategoryPage> {
  final _searchCtrl = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 350));

  MarketModuleData? _data;
  String _query = '';
  bool _loading = true;
  String? _error;
  bool _remoteSearching = false;
  List<MarketSearchResult> _remoteResults = [];
  String? _fetchingSymbol;
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    _data = widget.initialData;
    _loadCategory();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _debouncer.cancel();
      _searchSeq++;
      setState(() {
        _query = '';
        _remoteSearching = false;
        _remoteResults = [];
      });
      return;
    }

    final shouldRemoteSearch = widget.moduleKey != 'crypto';
    setState(() {
      _query = value;
      _remoteSearching = shouldRemoteSearch;
    });

    _debouncer.run(() async {
      if (!mounted) return;
      if (!shouldRemoteSearch) return;
      final seq = ++_searchSeq;
      try {
        final categoryFilter =
            (widget.moduleKey == 'us-stocks' ||
                    widget.moduleKey == 'indo-stocks')
                ? widget.moduleKey
                : null;
        final results = await PortalService.instance.searchMarket(
          query: trimmed,
          category: categoryFilter,
          limit: 15,
        );
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _remoteResults = results;
          _remoteSearching = false;
        });
      } catch (_) {
        if (!mounted || seq != _searchSeq) return;
        setState(() => _remoteSearching = false);
      }
    });
  }

  Future<void> _openSearchResult(MarketSearchResult item) async {
    if (_fetchingSymbol != null) return;
    setState(() => _fetchingSymbol = item.yahooSymbol);
    try {
      final quote = await PortalService.instance.getMarketQuote(
        symbol: item.yahooSymbol,
        ticker: item.ticker,
        name: item.name,
        icon: item.icon,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuoteDetailScreen(quote: quote),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load quote: $e')),
      );
    } finally {
      if (mounted) setState(() => _fetchingSymbol = null);
    }
  }

  Future<void> _loadCategory({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await PortalService.instance.getMarketByModule(
        widget.moduleKey,
        limit: 50,
        refresh: refresh,
      );
      if (!mounted) return;
      setState(() => _data = res);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final mod = _data;
    final quotes = (mod?.prices ?? const <MarketQuote>[]).where((item) {
      if (q.isEmpty) return true;
      return item.ticker.toLowerCase().contains(q) ||
          (item.name?.toLowerCase().contains(q) ?? false) ||
          (item.yahooSymbol?.toLowerCase().contains(q) ?? false);
    }).toList();
    final listings = (mod?.listings ?? const <CryptoListing>[]).where((coin) {
      if (q.isEmpty) return true;
      return coin.symbol.toLowerCase().contains(q) ||
          coin.name.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title, style: AppTheme.subhead()),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () => _loadCategory(refresh: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                style: AppTheme.bodySmall(AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search ${widget.title.toLowerCase()}...',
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
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null && mod == null)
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
              else if (_loading && mod == null)
                ...List.generate(
                  4,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: TradaSkeletonBox(height: 110),
                  ),
                )
              else ...[
                if (quotes.isNotEmpty)
                  _QuoteList(
                    quotes: quotes,
                    isYieldCategory: widget.moduleKey == 'us-treasury',
                  ),
                if (q.isNotEmpty && widget.moduleKey != 'crypto') ...[
                  if (quotes.isNotEmpty) const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'ON-DEMAND SEARCH',
                        style: AppTheme.caption(AppColors.textMuted).copyWith(
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_remoteSearching) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 1.8),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!_remoteSearching && _remoteResults.isEmpty)
                    Text(
                      'No extra symbols found for "${_query.trim()}".',
                      style: AppTheme.bodySmall(AppColors.textMuted),
                    )
                  else
                    ..._remoteResults.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _SearchResultTile(
                          item: item,
                          loading: _fetchingSymbol == item.yahooSymbol,
                          onTap: () => _openSearchResult(item),
                        ),
                      ),
                    ),
                ],
                if (listings.isNotEmpty) ...[
                  if (quotes.isNotEmpty) const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'CoinMarketCap Listings',
                                style: AppTheme.subhead(),
                              ),
                              if (mod?.fearAndGreed?.value != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Text(
                                    'F&G: ${mod!.fearAndGreed!.value}',
                                    style: AppTheme.mono(
                                      size: 11,
                                      color: AppColors.primaryHover,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Divider(color: AppColors.border, height: 1),
                        ...listings.map((coin) => _ListingRow(coin: coin)),
                      ],
                    ),
                  ),
                ],
                if (quotes.isEmpty && listings.isEmpty)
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
                        'No matching assets',
                        style: AppTheme.bodySmall(AppColors.textSecondary),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QuoteList extends StatelessWidget {
  final List<MarketQuote> quotes;
  final bool isYieldCategory;

  const _QuoteList({
    required this.quotes,
    this.isYieldCategory = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < quotes.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              thickness: 0.7,
              color: AppColors.border.withValues(alpha: 0.55),
            ),
          _QuoteListRow(
            quote: quotes[i],
            isYieldCategory: isYieldCategory,
          ),
        ],
      ],
    );
  }
}

class _QuoteListRow extends StatelessWidget {
  final MarketQuote quote;
  final bool isYieldCategory;

  const _QuoteListRow({
    required this.quote,
    this.isYieldCategory = false,
  });

  String _formatChangeText(MarketQuote q) {
    final pct = q.percentChange ?? 0;
    final rawChange = q.change ??
        (q.price != null && q.previousClose != null
            ? q.price! - q.previousClose!
            : null);

    final pctStr = '${pct > 0 ? '+' : ''}${pct.toStringAsFixed(2)}%';
    if (rawChange == null) return '($pctStr)';

    final abs = rawChange.abs();
    final decimals = isYieldCategory ? 3 : (abs >= 100 ? 0 : (abs >= 1 ? 2 : 4));
    final sign = rawChange > 0 ? '+' : (rawChange < 0 ? '-' : '');
    return '$sign${abs.toStringAsFixed(decimals)} ($pctStr)';
  }

  @override
  Widget build(BuildContext context) {
    final pct = quote.percentChange ?? 0;
    final deltaColor = pct > 0.001
        ? AppColors.success
        : (pct < -0.001 ? AppColors.error : AppColors.textMuted);
    final prefix = quote.currency == 'IDR' ? 'Rp ' : '\$';
    final priceText = quote.error != null
        ? 'Unavailable'
        : isYieldCategory && quote.price != null
            ? '${quote.price!.toStringAsFixed(2)}%'
            : formatPrice(quote.price, prefix: prefix);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => QuoteDetailScreen(quote: quote)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
        child: Row(
          children: [
            _TickerIcon(url: quote.icon, label: quote.ticker, size: 36),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quote.ticker,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.headline().copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    quote.name ?? quote.yahooSymbol ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption(AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 58,
              height: 24,
              child: CustomPaint(
                painter: _SparklinePainter(quote: quote, color: deltaColor),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  priceText,
                  style: AppTheme.mono(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatChangeText(quote),
                  style: AppTheme.mono(
                    size: 11,
                    weight: FontWeight.w600,
                    color: deltaColor,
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

class _SparklinePainter extends CustomPainter {
  final MarketQuote quote;
  final Color color;

  _SparklinePainter({required this.quote, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final padY = 2.5;
    final price = quote.price;
    if (price == null) {
      final midY = size.height / 2;
      _drawDashedLine(canvas, size.width, midY);
      return;
    }

    final prev = quote.previousClose ?? quote.open ?? price;
    final open = quote.open ?? prev;
    final low = quote.low ?? math.min(price, math.min(prev, open));
    final high = quote.high ?? math.max(price, math.max(prev, open));
    final pct = quote.percentChange ?? 0;

    var hash = 0;
    for (var i = 0; i < quote.ticker.length; i++) {
      hash = (hash * 31 + quote.ticker.codeUnitAt(i)) & 0x7fffffff;
    }
    double jitter(int idx) {
      final x = math.sin(hash + idx * 1.7) * 10000;
      return x - x.floorToDouble();
    }

    final mid = (high + low) / 2;
    final span = math.max(
      high - low,
      math.max((price - prev).abs(), price * 0.004),
    );
    final rawSeries = <double>[
      open,
      open + (jitter(1) - 0.5) * span * 0.45,
      pct >= 0
          ? low + span * (0.2 + jitter(2) * 0.35)
          : high - span * (0.1 + jitter(2) * 0.3),
      mid + (jitter(3) - 0.5) * span * 0.5,
      pct >= 0
          ? high - span * (0.05 + jitter(4) * 0.25)
          : low + span * (0.05 + jitter(4) * 0.25),
      mid + (price - mid) * 0.55 + (jitter(5) - 0.5) * span * 0.25,
      price,
    ];

    final minVal = math.min(rawSeries.reduce(math.min), prev);
    final maxVal = math.max(rawSeries.reduce(math.max), prev);
    final range = math.max(maxVal - minVal, 1e-6);

    double toY(double v) =>
        padY + ((maxVal - v) / range) * (size.height - padY * 2);

    _drawDashedLine(canvas, size.width, toY(prev));

    final path = Path();
    for (var i = 0; i < rawSeries.length; i++) {
      final x = (i / (rawSeries.length - 1)) * size.width;
      final y = toY(rawSeries[i]);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);
  }

  void _drawDashedLine(Canvas canvas, double width, double y) {
    final dashPaint = Paint()
      ..color = const Color(0xFF52525B)
      ..strokeWidth = 1.0;
    const dashWidth = 3.0;
    const dashSpace = 3.0;
    double startX = 0;
    while (startX < width) {
      canvas.drawLine(
        Offset(startX, y),
        Offset(math.min(startX + dashWidth, width), y),
        dashPaint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.quote.ticker != quote.ticker ||
      oldDelegate.quote.price != quote.price ||
      oldDelegate.color != color;
}

class _TickerIcon extends StatelessWidget {
  final String? url;
  final String label;
  final double size;

  const _TickerIcon({
    required this.url,
    required this.label,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Text(
        label.isNotEmpty ? label.substring(0, label.length >= 2 ? 2 : 1) : '?',
        style: AppTheme.mono(
          size: size * 0.36,
          weight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );

    if (url == null || url!.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _ListingRow extends StatelessWidget {
  final CryptoListing coin;

  const _ListingRow({required this.coin});

  @override
  Widget build(BuildContext context) {
    final ch24h = coin.percentChange24h ?? 0;
    final isPos = ch24h >= 0;
    final deltaColor = isPos ? AppColors.success : AppColors.error;

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CryptoDetailScreen(coin: coin),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '#${coin.cmcRank}',
                style: AppTheme.mono(size: 11, color: AppColors.textMuted),
              ),
            ),
            _TickerIcon(
              url: coin.icon ??
                  'https://s2.coinmarketcap.com/static/img/coins/64x64/${coin.id}.png',
              label: coin.symbol,
              size: 26,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coin.name,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodySmall(AppColors.textPrimary)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${coin.symbol} • MCap ${formatCompactMoney(coin.marketCap)}',
                    style: AppTheme.mono(size: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatPrice(coin.price),
                  style: AppTheme.mono(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${isPos ? '+' : ''}${ch24h.toStringAsFixed(2)}%',
                  style: AppTheme.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: deltaColor,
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

class QuoteDetailScreen extends StatelessWidget {
  final MarketQuote quote;

  const QuoteDetailScreen({super.key, required this.quote});

  @override
  Widget build(BuildContext context) {
    final pct = quote.percentChange ?? 0;
    final chg = quote.change ?? 0;
    final isPos = pct >= 0;
    final deltaColor = isPos ? AppColors.success : AppColors.error;
    final prefix = quote.currency == 'IDR' ? 'Rp ' : '\$';
    final hasRange = quote.low != null &&
        quote.high != null &&
        quote.price != null &&
        quote.high! > quote.low!;
    final rangePct = hasRange
        ? ((quote.price! - quote.low!) / (quote.high! - quote.low!))
            .clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(quote.ticker, style: AppTheme.headline().copyWith(fontSize: 18)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _TickerIcon(
                        url: quote.icon,
                        label: quote.ticker,
                        size: 38,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quote.ticker,
                              style: AppTheme.headline().copyWith(fontSize: 18),
                            ),
                            if (quote.name != null && quote.name!.isNotEmpty)
                              Text(
                                quote.name!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.caption(AppColors.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      if (quote.yahooSymbol != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            quote.yahooSymbol!,
                            style: AppTheme.mono(
                              size: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (quote.error != null)
                    Text(
                      quote.error!,
                      style: AppTheme.bodySmall(AppColors.error),
                    )
                  else ...[
                    Text(
                      formatPrice(quote.price, prefix: prefix),
                      style: AppTheme.mono(
                        size: 28,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: deltaColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${isPos ? '+' : ''}${chg.toStringAsFixed(2)} (${isPos ? '+' : ''}${pct.toStringAsFixed(2)}%)',
                            style: AppTheme.mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: deltaColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (hasRange) ...[
                    const SizedBox(height: 18),
                    const Divider(color: AppColors.border, height: 1),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'L ${formatPrice(quote.low, prefix: prefix)}',
                          style: AppTheme.mono(
                            size: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          'Intraday Range',
                          style: AppTheme.caption(AppColors.textSecondary),
                        ),
                        Text(
                          'H ${formatPrice(quote.high, prefix: prefix)}',
                          style: AppTheme.mono(
                            size: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: rangePct,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _MetricRow(
                    label: 'Open',
                    value: quote.open != null
                        ? formatPrice(quote.open, prefix: prefix)
                        : '--',
                  ),
                  _MetricRow(
                    label: 'Previous Close',
                    value: quote.previousClose != null
                        ? formatPrice(quote.previousClose, prefix: prefix)
                        : '--',
                  ),
                  _MetricRow(
                    label: 'Day High',
                    value: quote.high != null
                        ? formatPrice(quote.high, prefix: prefix)
                        : '--',
                  ),
                  _MetricRow(
                    label: 'Day Low',
                    value: quote.low != null
                        ? formatPrice(quote.low, prefix: prefix)
                        : '--',
                  ),
                  _MetricRow(
                    label: 'Volume',
                    value: quote.volume != null
                        ? formatCompactMoney(quote.volume)
                        : '--',
                  ),
                  _MetricRow(
                    label: 'Currency',
                    value: quote.currency ?? 'USD',
                  ),
                  if (quote.updatedAt != null)
                    _MetricRow(
                      label: 'Updated',
                      value: formatRelativeDate(
                        DateTime.tryParse(quote.updatedAt!),
                      ),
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

class CryptoDetailScreen extends StatelessWidget {
  final CryptoListing coin;

  const CryptoDetailScreen({super.key, required this.coin});

  @override
  Widget build(BuildContext context) {
    final ch24h = coin.percentChange24h ?? 0;
    final isPos = ch24h >= 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${coin.name} (${coin.symbol})', style: AppTheme.subhead()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.mediumGlow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'RANK #${coin.cmcRank}',
                        style: AppTheme.mono(
                          size: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      coin.slug,
                      style: AppTheme.mono(
                        size: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  formatPrice(coin.price),
                  style: AppTheme.mono(
                    size: 28,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '24h Change: ${isPos ? '+' : ''}${ch24h.toStringAsFixed(2)}%',
                  style: AppTheme.mono(
                    size: 13,
                    weight: FontWeight.w700,
                    color: isPos ? AppColors.success : AppColors.error,
                  ),
                ),
                const SizedBox(height: 14),
                JustifiedBodyText(
                  'Live CoinMarketCap asset metrics for ${coin.name} (${coin.symbol}), displaying multi-timeframe momentum deltas, market capitalization, 24-hour trading volume, and supply circulation.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: [
              _DeltaTile(label: '1H CHANGE', value: coin.percentChange1h),
              _DeltaTile(label: '24H CHANGE', value: coin.percentChange24h),
              _DeltaTile(label: '7D CHANGE', value: coin.percentChange7d),
              _DeltaTile(label: '30D CHANGE', value: coin.percentChange30d),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _MetricRow(
                  label: 'Market Cap',
                  value: formatCompactMoney(coin.marketCap),
                ),
                _MetricRow(
                  label: 'Volume (24h)',
                  value: formatCompactMoney(coin.volume24h),
                ),
                _MetricRow(
                  label: 'Fully Diluted Cap',
                  value: formatCompactMoney(coin.fullyDilutedMarketCap),
                ),
                _MetricRow(
                  label: 'MCap Dominance',
                  value: coin.marketCapDominance != null
                      ? '${coin.marketCapDominance!.toStringAsFixed(2)}%'
                      : '--',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaTile extends StatelessWidget {
  final String label;
  final double? value;

  const _DeltaTile({required this.label, this.value});

  @override
  Widget build(BuildContext context) {
    final hasVal = value != null;
    final numVal = value ?? 0;
    final isPos = numVal >= 0;
    final color = !hasVal
        ? AppColors.textMuted
        : isPos
            ? AppColors.success
            : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTheme.overline(AppColors.textMuted)),
          const SizedBox(height: 4),
          Text(
            hasVal ? '${isPos ? '+' : ''}${numVal.toStringAsFixed(2)}%' : '--',
            style: AppTheme.mono(
              size: 14,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTheme.bodySmall(AppColors.textSecondary)),
          Text(
            value,
            style: AppTheme.mono(
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final MarketSearchResult item;
  final bool loading;
  final VoidCallback onTap;

  const _SearchResultTile({
    required this.item,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (item.name.isNotEmpty) item.name,
      if (item.exchange != null && item.exchange!.isNotEmpty) item.exchange!,
    ];

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: loading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _TickerIcon(url: item.icon, label: item.ticker, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.ticker,
                      style: AppTheme.headline().copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty)
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.caption(AppColors.textMuted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (loading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
