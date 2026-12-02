import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../services/portal_service.dart';
import '../widgets/trada_widgets.dart';

class MarketTab extends StatefulWidget {
  const MarketTab({super.key});

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  static const _categories = [
    (key: 'all', label: 'All'),
    (key: 'index-commodity', label: 'Index & Gold'),
    (key: 'us-stocks', label: 'US Stocks'),
    (key: 'indo-stocks', label: 'Indo Stocks'),
    (key: 'us-treasury', label: 'US Treasury'),
    (key: 'crypto', label: 'Crypto'),
  ];

  String _selectedCategory = 'all';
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
      if (_selectedCategory == 'all') {
        final data = await PortalService.instance.getMarketOverview(
          limit: 12,
          refresh: refresh,
        );
        if (!mounted) return;
        setState(() => _modules = data);
      } else {
        final single = await PortalService.instance.getMarketByModule(
          _selectedCategory,
          limit: 25,
          refresh: refresh,
        );
        if (!mounted) return;
        setState(() => _modules = [single]);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
                child: Text('Market Terminal', style: AppTheme.headline()),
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
          const SizedBox(height: 6),
          const JustifiedBodyText(
            'Track live asset prices across global equities, Indonesian stocks, commodities, treasury yields, and CoinMarketCap cryptocurrency rankings.',
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final cat = _categories[idx];
                final active = cat.key == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat.label),
                  selected: active,
                  onSelected: (_) {
                    setState(() => _selectedCategory = cat.key);
                    _loadMarkets();
                  },
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  side: BorderSide(
                    color: active ? AppColors.primary : AppColors.borderStrong,
                  ),
                  labelStyle: AppTheme.caption(
                    active ? AppColors.primaryHover : AppColors.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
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
          else if (_loading && _modules.isEmpty)
            ...List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: TradaSkeletonBox(height: 110),
              ),
            )
          else
            ..._modules.map((mod) => _ModuleSection(mod: mod)),
        ],
      ),
    );
  }
}

class _ModuleSection extends StatelessWidget {
  final MarketModuleData mod;

  const _ModuleSection({required this.mod});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(mod.label, style: AppTheme.subhead()),
              const SizedBox(width: 8),
              Text(
                '(${mod.prices.length})',
                style: AppTheme.mono(size: 12, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.48,
            ),
            itemCount: mod.prices.length,
            itemBuilder: (_, idx) => _QuoteCard(quote: mod.prices[idx]),
          ),
          if (mod.listings.isNotEmpty) ...[
            const SizedBox(height: 16),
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
                        if (mod.fearAndGreed?.value != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'F&G: ${mod.fearAndGreed!.value}',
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
                  ...mod.listings.map((coin) => _ListingRow(coin: coin)),
                ],
              ),
            ),
          ],
        ],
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
