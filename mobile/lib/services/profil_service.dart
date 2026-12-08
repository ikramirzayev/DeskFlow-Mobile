import '../models/profil.dart';
import 'api_service.dart';

/// /api/profil uç noktaları. Token'ı ApiService'teki interceptor ekler.
class ProfilService {
  final ApiService _api;

  ProfilService(this._api);

  Future<Profil> getir() async {
    try {
      final cevap = await _api.dio.get<Map<String, dynamic>>('/api/profil');
      return Profil.fromJson(cevap.data!);
    } catch (e) {
      throw ApiService.hataCevir(e);
    }
  }

  /// 200: güncel profil. 400: doğrulama, 409: öğrenci no başka hesapta.
  Future<Profil> guncelle({
    required String ad,
    required String soyad,
    required String ogrenciNo,
  }) async {
    try {
      final cevap = await _api.dio.put<Map<String, dynamic>>(
        '/api/profil',
        data: {
          'ad': ad.trim(),
          'soyad': soyad.trim(),
          'ogrenciNo': ogrenciNo.trim(),
        },
      );
      return Profil.fromJson(cevap.data!);
    } catch (e) {
      throw ApiService.hataCevir(e);
    }
  }

  /// 204: değişti. 400: mevcut şifre hatalı ya da yeni şifre kurallara uymuyor.
  Future<void> sifreDegistir({
    required String mevcutSifre,
    required String yeniSifre,
  }) async {
    try {
      await _api.dio.post<void>(
        '/api/profil/sifre',
        data: {'mevcutSifre': mevcutSifre, 'yeniSifre': yeniSifre},
      );
    } catch (e) {
      throw ApiService.hataCevir(e);
    }
  }
}
