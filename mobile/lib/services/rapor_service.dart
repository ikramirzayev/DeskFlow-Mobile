import '../models/rapor_ozeti.dart';
import 'api_service.dart';

/// Yönetici raporları. API bu uç noktayı sadece Yonetici rolüne açar (öğrenci için 403).
class RaporService {
  final ApiService _api;

  RaporService(this._api);

  /// Bugün dahil son [gun] günün özeti (1–90).
  Future<RaporOzeti> ozet({int gun = 7}) async {
    try {
      final cevap = await _api.dio.get(
        '/api/raporlar/ozet',
        queryParameters: {'gun': gun},
      );
      return RaporOzeti.fromJson(cevap.data as Map<String, dynamic>);
    } catch (e) {
      throw ApiService.hataCevir(e);
    }
  }
}
