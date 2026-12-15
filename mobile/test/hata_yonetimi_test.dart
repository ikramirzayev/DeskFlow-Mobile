import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskflow_mobile/services/api_service.dart';
import 'package:deskflow_mobile/services/profil_service.dart';

import 'yardimcilar.dart';

DioException baglantiHatasi(DioExceptionType tur) => DioException(
      requestOptions: RequestOptions(path: '/api/profil'),
      type: tur,
    );

void main() {
  group('Bağlantı sorunları', () {
    test('API kapalıysa "Sunucuya ulaşılamıyor"', () {
      for (final tur in [
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
      ]) {
        expect(
          ApiService.hataCevir(baglantiHatasi(tur)).mesaj,
          contains('Sunucuya ulaşılamıyor'),
          reason: '$tur',
        );
      }
    });

    test('Cevap gecikirse ayrı bir mesaj verir', () {
      final hata = ApiService.hataCevir(baglantiHatasi(DioExceptionType.receiveTimeout));

      expect(hata.mesaj, contains('zamanında yanıt vermedi'));
    });

    test('Hata HTTP koduna bağlı değilse durum kodu boştur', () {
      final hata = ApiService.hataCevir(baglantiHatasi(DioExceptionType.connectionError));

      expect(hata.durumKodu, isNull);
    });
  });

  group('Sunucu hataları', () {
    test('500 gelirse API\'nin Türkçe mesajı gösterilir', () async {
      final adapter = KaydedenAdapter(500, {
        'mesaj': 'Sunucuda beklenmeyen bir hata oluştu. Lütfen biraz sonra tekrar deneyin.',
      });

      await expectLater(
        ProfilService(apiIle(adapter)).getir(),
        throwsA(
          isA<ApiHatasi>()
              .having((h) => h.durumKodu, 'durumKodu', 500)
              .having((h) => h.mesaj, 'mesaj', startsWith('Sunucuda beklenmeyen')),
        ),
      );
    });

    test('Mesajsız 500 genel mesaja düşer ve kodu yazar', () async {
      final adapter = KaydedenAdapter(500, {});

      await expectLater(
        ProfilService(apiIle(adapter)).getir(),
        throwsA(isA<ApiHatasi>().having((h) => h.mesaj, 'mesaj', 'Beklenmeyen bir hata oluştu (500).')),
      );
    });

    test('403 gelirse API mesajı varsa o, yoksa genel mesaj', () {
      DioException cevap(Object veri) => DioException(
            requestOptions: RequestOptions(path: '/api/raporlar/ozet'),
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: RequestOptions(path: '/api/raporlar/ozet'),
              statusCode: 403,
              data: veri,
            ),
          );

      expect(ApiService.hataCevir(cevap({})).mesaj, 'Bu işlem için yetkiniz yok.');
      expect(
        ApiService.hataCevir(cevap({'mesaj': 'Sadece yöneticiler görebilir.'})).mesaj,
        'Sadece yöneticiler görebilir.',
      );
    });

    test('Dio dışı bir hata uygulamayı çökertmez', () {
      expect(ApiService.hataCevir(StateError('x')).mesaj, 'Beklenmeyen bir hata oluştu.');
    });
  });
}
