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

  List<MarketModuleData> _modules = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMarkets();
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
          Row(
            children: [
              Expanded(
                child: Text('Market', style: AppTheme.headline()),
              ),
              IconButton(
                onPressed: () => _loadMarkets(refresh: true),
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
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.48,
              ),
              itemCount: previewQuotes.length,
              itemBuilder: (_, idx) => _QuoteCard(quote: previewQuotes[idx]),
            )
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
        actions: [
          IconButton(
            onPressed: () => _loadCategory(refresh: true),
            icon: Icon(
              Icons.refresh_rounded,
              color: _loading
                  ? AppColors.primaryHover
                  : AppColors.textSecondary,
            ),
          ),
        ],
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
                onChanged: (v) => _debouncer.run(() {
                  if (mounted) setState(() => _query = v);
                }),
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
                            _debouncer.cancel();
                            _searchCtrl.clear();
                            setState(() => _query = '');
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
                  GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.48,
                    ),
                    itemCount: quotes.length,
                    itemBuilder: (_, idx) => _QuoteCard(quote: quotes[idx]),
                  ),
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

class _QuoteCard extends StatelessWidget {
  final MarketQuote quote;

  const _QuoteCard({required this.quote});

  @override
  Widget build(BuildContext context) {
    final pct = quote.percentChange ?? 0;
    final isPos = pct >= 0;
    final deltaColor = isPos ? AppColors.success : AppColors.error;
    final prefix = quote.currency == 'IDR' ? 'Rp ' : '\$';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quote.ticker,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: deltaColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${isPos ? '+' : ''}${pct.toStringAsFixed(2)}%',
                  style: AppTheme.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: deltaColor,
                  ),
                ),
              ),
            ],
          ),
          Text(
            quote.name ?? quote.yahooSymbol ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption(AppColors.textMuted),
          ),
          Text(
            quote.error != null
                ? 'Unavailable'
                : formatPrice(quote.price, prefix: prefix),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.mono(
              size: 15,
              weight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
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
              width: 30,
              child: Text(
                '#${coin.cmcRank}',
                style: AppTheme.mono(size: 11, color: AppColors.textMuted),
              ),
            ),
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
