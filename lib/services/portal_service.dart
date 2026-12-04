import '../models/models.dart';
import 'api_client.dart';

class PortalService {
  PortalService._();
  static final PortalService instance = PortalService._();

  final ApiClient _api = ApiClient.instance;

  Future<List<TradingSignal>> getSignals({bool refresh = false}) async {
    final res = await _api.get(
      '/signal',
      forceRefresh: refresh,
    ) as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(TradingSignal.fromJson)
        .toList();
  }

  Future<List<TradingSignal>> getSignalsBySender(String senderId) async {
    final res = await _api.get(
      '/signal/sender/$senderId',
      forceRefresh: true,
    ) as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(TradingSignal.fromJson)
        .toList();
  }

  Future<List<InformationItem>> getAllInformation({
    bool refresh = false,
  }) async {
    final res = await _api.get(
      '/information',
      forceRefresh: refresh,
    ) as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(InformationItem.fromJson)
        .toList();
  }

  Future<InformationItem> getInformationDetail(int id) async {
    final res = await _api.get('/information/$id') as Map<String, dynamic>;
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) throw ApiException('Briefing not found.');
    return InformationItem.fromJson(data);
  }

  Future<FearAndGreedData?> getFearAndGreed({bool refresh = false}) async {
    final res = await _api.get(
      '/market/crypto/fear-and-greed',
      forceRefresh: refresh,
    ) as Map<String, dynamic>;
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return FearAndGreedData.fromJson(data);
    }
    return null;
  }

  Future<List<MarketModuleInfo>> getMarketModules() async {
    final res = await _api.get('/market/modules') as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(MarketModuleInfo.fromJson)
        .toList();
  }

  Future<List<MarketModuleData>> getMarketOverview({
    String? module,
    int limit = 10,
    bool refresh = false,
  }) async {
    final res = await _api.get(
      '/market',
      params: {
        if (module != null && module.isNotEmpty) 'module': module,
        'limit': '$limit',
        if (refresh) 'refresh': 'true',
      },
      forceRefresh: refresh,
    ) as Map<String, dynamic>;

    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(MarketModuleData.fromJson)
          .toList();
    }
    if (raw is Map<String, dynamic>) {
      final modulesMap = (raw['modules'] is Map<String, dynamic>)
          ? raw['modules'] as Map<String, dynamic>
          : raw;

      return modulesMap.values
          .whereType<Map<String, dynamic>>()
          .map(MarketModuleData.fromJson)
          .toList();
    }
    return const [];
  }

  Future<MarketModuleData> getMarketByModule(
    String moduleKey, {
    int limit = 15,
    String convert = 'USD',
    bool refresh = false,
  }) async {
    final res = await _api.get(
      '/market/$moduleKey',
      params: {
        'limit': '$limit',
        'convert': convert,
        if (refresh) 'refresh': 'true',
      },
      forceRefresh: refresh,
    ) as Map<String, dynamic>;

    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) throw ApiException('Market module data unavailable.');
    return MarketModuleData.fromJson(data);
  }

  Future<List<CryptoListing>> getCryptoListings({
    int limit = 50,
    String convert = 'USD',
    bool refresh = false,
  }) async {
    final res = await _api.get(
      '/market/crypto/listings',
      params: {
        'start': '1',
        'limit': '$limit',
        'convert': convert,
        if (refresh) 'refresh': 'true',
      },
      forceRefresh: refresh,
    ) as Map<String, dynamic>;

    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CryptoListing.fromJson)
        .toList();
  }

  Future<List<MarketSearchResult>> searchMarket({
    required String query,
    String? category,
    int limit = 15,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final params = <String, String>{
      'q': trimmed,
      'limit': limit.toString(),
      if (category != null && category.isNotEmpty) 'category': category,
    };
    final res =
        await _api.get('/market/search', params: params) as Map<String, dynamic>;
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(MarketSearchResult.fromJson)
        .toList();
  }

  Future<MarketQuote> getMarketQuote({
    required String symbol,
    String? ticker,
    String? name,
    String? icon,
    bool refresh = false,
  }) async {
    final params = <String, String>{
      'symbol': symbol,
      if (ticker != null && ticker.isNotEmpty) 'ticker': ticker,
      if (name != null && name.isNotEmpty) 'name': name,
      if (icon != null && icon.isNotEmpty) 'icon': icon,
      if (refresh) 'refresh': 'true',
    };
    final res = await _api.get(
      '/market/quote',
      params: params,
      forceRefresh: refresh,
    ) as Map<String, dynamic>;
    final data = res['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
    return MarketQuote.fromJson(data);
  }

  Future<List<NewsArticle>> getNews({
    String topic = 'finance',
    String? inTitle,
    bool refresh = false,
  }) async {
    final res = await _api.get(
      '/news',
      params: {
        'topic': topic,
        if (inTitle != null && inTitle.trim().isNotEmpty)
          'in_title': inTitle.trim(),
        if (refresh) 'refresh': 'true',
      },
      forceRefresh: refresh,
    ) as Map<String, dynamic>;

    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(NewsArticle.fromJson)
        .toList();
  }

  Future<NewsArticle> getNewsDetail(String uuid) async {
    final encoded = Uri.encodeComponent(uuid);
    final res = await _api.get('/news/$encoded') as Map<String, dynamic>;
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) throw ApiException('News article not found.');
    return NewsArticle.fromJson(data);
  }
}
