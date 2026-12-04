class AuthUser {
  final int id;
  final String? supabaseId;
  final String username;
  final String email;
  final String role;
  final DateTime? createdAt;

  const AuthUser({
    required this.id,
    this.supabaseId,
    required this.username,
    required this.email,
    required this.role,
    this.createdAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: _toInt(json['id']) ?? 0,
      supabaseId: json['supabase_id']?.toString(),
      username: json['username']?.toString() ?? 'Trader',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      createdAt: _toDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'supabase_id': supabaseId,
        'username': username,
        'email': email,
        'role': role,
        'created_at': createdAt?.toIso8601String(),
      };
}

class TradingSignal {
  final int id;
  final String symbol;
  final String type;
  final String status;
  final double? entryPrice;
  final double? slPrice;
  final double? tpPrice;
  final String? senderId;
  final String sender;
  final DateTime? createdAt;

  const TradingSignal({
    required this.id,
    required this.symbol,
    required this.type,
    required this.status,
    this.entryPrice,
    this.slPrice,
    this.tpPrice,
    this.senderId,
    required this.sender,
    this.createdAt,
  });

  factory TradingSignal.fromJson(Map<String, dynamic> json) {
    final rawSender = json['sender'];
    final senderName = rawSender is Map
        ? (rawSender['username']?.toString() ?? 'System')
        : (rawSender?.toString() ?? 'System');

    return TradingSignal(
      id: _toInt(json['id']) ?? 0,
      symbol: json['symbol']?.toString() ?? '-',
      type: json['type']?.toString() ?? 'Long',
      status: json['status']?.toString() ?? 'active',
      entryPrice: _toDouble(json['entry_price']),
      slPrice: _toDouble(json['sl_price']),
      tpPrice: _toDouble(json['tp_price']),
      senderId: json['sender_id']?.toString(),
      sender: senderName,
      createdAt: _toDate(json['created_at']),
    );
  }

  bool get isLong => type.toLowerCase() == 'long';

  String? get riskRewardLabel {
    if (entryPrice == null || slPrice == null || tpPrice == null) return null;
    final risk = (entryPrice! - slPrice!).abs();
    final reward = (tpPrice! - entryPrice!).abs();
    if (risk <= 0) return null;
    return (reward / risk).toStringAsFixed(2);
  }
}

class InformationItem {
  final int id;
  final String title;
  final String body;
  final String? imageUrl;
  final String? senderId;
  final String sender;
  final DateTime? createdAt;

  const InformationItem({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    this.senderId,
    required this.sender,
    this.createdAt,
  });

  factory InformationItem.fromJson(Map<String, dynamic> json) {
    final rawSender = json['sender'];
    final senderName = rawSender is Map
        ? (rawSender['username']?.toString() ?? 'System')
        : (rawSender?.toString() ?? 'System');

    return InformationItem(
      id: _toInt(json['id']) ?? 0,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      senderId: json['sender_id']?.toString(),
      sender: senderName,
      createdAt: _toDate(json['created_at']),
    );
  }
}

class MarketQuote {
  final String ticker;
  final String? yahooSymbol;
  final String? name;
  final String? icon;
  final double? price;
  final double? previousClose;
  final double? change;
  final double? percentChange;
  final double? high;
  final double? low;
  final double? open;
  final double? volume;
  final String? currency;
  final String? exchange;
  final String? updatedAt;
  final String? source;
  final String? error;

  const MarketQuote({
    required this.ticker,
    this.yahooSymbol,
    this.name,
    this.icon,
    this.price,
    this.previousClose,
    this.change,
    this.percentChange,
    this.high,
    this.low,
    this.open,
    this.volume,
    this.currency,
    this.exchange,
    this.updatedAt,
    this.source,
    this.error,
  });

  factory MarketQuote.fromJson(Map<String, dynamic> json) {
    return MarketQuote(
      ticker: json['ticker']?.toString() ?? '',
      yahooSymbol: json['yahoo_symbol']?.toString(),
      name: json['name']?.toString(),
      icon: json['icon']?.toString(),
      price: _toDouble(json['price']),
      previousClose: _toDouble(json['previous_close']),
      change: _toDouble(json['change']),
      percentChange: _toDouble(json['percent_change']),
      high: _toDouble(json['high']),
      low: _toDouble(json['low']),
      open: _toDouble(json['open']),
      volume: _toDouble(json['volume']),
      currency: json['currency']?.toString(),
      exchange: json['exchange']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      source: json['source']?.toString(),
      error: json['error']?.toString(),
    );
  }
}

class FearAndGreedData {
  final int? value;
  final String? valueClassification;
  final String? updateTime;

  const FearAndGreedData({
    this.value,
    this.valueClassification,
    this.updateTime,
  });

  factory FearAndGreedData.fromJson(Map<String, dynamic> json) {
    return FearAndGreedData(
      value: _toInt(json['value']),
      valueClassification: json['value_classification']?.toString(),
      updateTime: json['update_time']?.toString(),
    );
  }
}

class CryptoListing {
  final int id;
  final int cmcRank;
  final String name;
  final String symbol;
  final String slug;
  final String? icon;
  final double? circulatingSupply;
  final double? totalSupply;
  final double? maxSupply;
  final double? price;
  final double? volume24h;
  final double? volumeChange24h;
  final double? percentChange1h;
  final double? percentChange24h;
  final double? percentChange7d;
  final double? percentChange30d;
  final double? marketCap;
  final double? marketCapDominance;
  final double? fullyDilutedMarketCap;
  final String? convert;
  final String? lastUpdated;

  const CryptoListing({
    required this.id,
    required this.cmcRank,
    required this.name,
    required this.symbol,
    required this.slug,
    this.icon,
    this.circulatingSupply,
    this.totalSupply,
    this.maxSupply,
    this.price,
    this.volume24h,
    this.volumeChange24h,
    this.percentChange1h,
    this.percentChange24h,
    this.percentChange7d,
    this.percentChange30d,
    this.marketCap,
    this.marketCapDominance,
    this.fullyDilutedMarketCap,
    this.convert,
    this.lastUpdated,
  });

  factory CryptoListing.fromJson(Map<String, dynamic> json) {
    return CryptoListing(
      id: _toInt(json['id']) ?? 0,
      cmcRank: _toInt(json['cmc_rank']) ?? 0,
      name: json['name']?.toString() ?? '',
      symbol: json['symbol']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      icon: json['icon']?.toString(),
      circulatingSupply: _toDouble(json['circulating_supply']),
      totalSupply: _toDouble(json['total_supply']),
      maxSupply: _toDouble(json['max_supply']),
      price: _toDouble(json['price']),
      volume24h: _toDouble(json['volume_24h']),
      volumeChange24h: _toDouble(json['volume_change_24h']),
      percentChange1h: _toDouble(json['percent_change_1h']),
      percentChange24h: _toDouble(json['percent_change_24h']),
      percentChange7d: _toDouble(json['percent_change_7d']),
      percentChange30d: _toDouble(json['percent_change_30d']),
      marketCap: _toDouble(json['market_cap']),
      marketCapDominance: _toDouble(json['market_cap_dominance']),
      fullyDilutedMarketCap: _toDouble(json['fully_diluted_market_cap']),
      convert: json['convert']?.toString(),
      lastUpdated: json['last_updated']?.toString(),
    );
  }
}

class MarketModuleData {
  final String module;
  final String label;
  final List<MarketQuote> prices;
  final FearAndGreedData? fearAndGreed;
  final List<CryptoListing> listings;

  const MarketModuleData({
    required this.module,
    required this.label,
    required this.prices,
    this.fearAndGreed,
    this.listings = const [],
  });

  factory MarketModuleData.fromJson(Map<String, dynamic> json) {
    final rawPrices = json['prices'] as List<dynamic>? ?? const [];
    final marketMap = json['market'] as Map<String, dynamic>?;
    final rawListings = marketMap?['listings'] as List<dynamic>? ?? const [];
    final rawFg = marketMap?['fear_and_greed'] as Map<String, dynamic>?;

    return MarketModuleData(
      module: json['module']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      prices: rawPrices
          .whereType<Map<String, dynamic>>()
          .map(MarketQuote.fromJson)
          .toList(),
      fearAndGreed: rawFg != null ? FearAndGreedData.fromJson(rawFg) : null,
      listings: rawListings
          .whereType<Map<String, dynamic>>()
          .map(CryptoListing.fromJson)
          .toList(),
    );
  }
}

class MarketModuleInfo {
  final String key;
  final String label;

  const MarketModuleInfo({required this.key, required this.label});

  factory MarketModuleInfo.fromJson(Map<String, dynamic> json) {
    return MarketModuleInfo(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
    );
  }
}

class NewsArticle {
  final String? uuid;
  final String? id;
  final String title;
  final String? incipit;
  final String? description;
  final String? snippet;
  final String? content;
  final String? body;
  final String? fullText;
  final String? url;
  final String? originalUrl;
  final String? source;
  final String? publisher;
  final String? author;
  final List<String> authors;
  final List<String> topics;
  final String? publishedAt;
  final String? imageUrl;
  final String? thumbnail;

  const NewsArticle({
    this.uuid,
    this.id,
    required this.title,
    this.incipit,
    this.description,
    this.snippet,
    this.content,
    this.body,
    this.fullText,
    this.url,
    this.originalUrl,
    this.source,
    this.publisher,
    this.author,
    this.authors = const [],
    this.topics = const [],
    this.publishedAt,
    this.imageUrl,
    this.thumbnail,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final rawAuthors = json['authors'];
    final rawTopics = json['topics'];
    return NewsArticle(
      uuid: json['uuid']?.toString(),
      id: json['id']?.toString(),
      title: json['title']?.toString() ?? '',
      incipit: json['incipit']?.toString(),
      description: json['description']?.toString(),
      snippet: json['snippet']?.toString(),
      content: json['content']?.toString(),
      body: json['body']?.toString(),
      fullText: json['full_text']?.toString(),
      url: json['url']?.toString(),
      originalUrl: json['original_url']?.toString(),
      source: json['source']?.toString(),
      publisher: json['publisher']?.toString(),
      author: json['author']?.toString(),
      authors: rawAuthors is List
          ? rawAuthors.map((e) => e.toString()).toList()
          : const [],
      topics: rawTopics is List
          ? rawTopics.map((e) => e.toString()).toList()
          : const [],
      publishedAt: json['published_at']?.toString(),
      imageUrl: json['image_url']?.toString(),
      thumbnail: json['thumbnail']?.toString(),
    );
  }

  String? get bestCover => thumbnail ?? imageUrl;
  String get bestPublisher => publisher ?? source ?? 'Finance Wire';
  String get bestSummary => incipit ?? description ?? snippet ?? '';
  String get bestBody =>
      body ?? content ?? fullText ?? description ?? snippet ?? 'No full article content available.';
  String? get bestOriginalUrl => originalUrl ?? url;
}

class MarketSearchResult {
  final String ticker;
  final String yahooSymbol;
  final String name;
  final String? exchange;
  final String? quoteType;
  final String? currency;
  final String? icon;

  MarketSearchResult({
    required this.ticker,
    required this.yahooSymbol,
    required this.name,
    this.exchange,
    this.quoteType,
    this.currency,
    this.icon,
  });

  factory MarketSearchResult.fromJson(Map<String, dynamic> json) {
    return MarketSearchResult(
      ticker: json['ticker']?.toString() ?? json['yahoo_symbol']?.toString() ?? '',
      yahooSymbol: json['yahoo_symbol']?.toString() ?? json['ticker']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      exchange: json['exchange']?.toString(),
      quoteType: json['quote_type']?.toString(),
      currency: json['currency']?.toString(),
      icon: json['icon']?.toString(),
    );
  }
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  return int.tryParse(value.toString());
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
