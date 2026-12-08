import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:deskflow_mobile/models/profil.dart';
import 'package:deskflow_mobile/screens/sifre_degistir_screen.dart';
import 'package:deskflow_mobile/services/api_service.dart';
import 'package:deskflow_mobile/services/profil_service.dart';

import 'yardimcilar.dart';

const ornekProfil = {
  'email': 'ikram@ornek.com',
  'ad': 'İkram',
  'soyad': 'İrzayev',
  'ogrenciNo': '23290067',
  'kayitTarihi': '2026-10-01T10:00:00',
  'roller': ['Ogrenci'],
  'ozet': {
    'toplam': 7,
    'yaklasan': 1,
    'tamamlanan': 4,
    'gelinmeyen': 1,
    'iptal': 1,
  },
};

void main() {
  group('Profil modeli', () {
    test('fromJson alanları ve özeti okur', () {
      final profil = Profil.fromJson(ornekProfil);

      expect(profil.adSoyad, 'İkram İrzayev');
      expect(profil.yoneticiMi, isFalse);
      expect(profil.ozet.toplam, 7);
      expect(profil.ozet.tamamlanan, 4);
    });
  });

  group('ProfilDogrulama', () {
    test('kurallar API ile aynı', () {
      expect(ProfilDogrulama.ad('  '), isNotNull);
      expect(ProfilDogrulama.ad('Zeynep'), isNull);
      expect(ProfilDogrulama.ogrenciNo('1234567'), isNotNull);
      expect(ProfilDogrulama.ogrenciNo('12a45678'), isNotNull);
      expect(ProfilDogrulama.ogrenciNo('23290067'), isNull);
      expect(ProfilDogrulama.yeniSifre('abc12'), isNotNull);
      expect(ProfilDogrulama.yeniSifre('abcdef'), isNotNull);
      expect(ProfilDogrulama.yeniSifre('123456'), isNotNull);
      expect(ProfilDogrulama.yeniSifre('abc123'), isNull);
      expect(ProfilDogrulama.sifreTekrar('abc124', 'abc123'), 'Şifreler eşleşmiyor.');
      expect(ProfilDogrulama.sifreTekrar('abc123', 'abc123'), isNull);
    });
  });

  group('ProfilService', () {
    test('getir GET /api/profil atar ve cevabı okur', () async {
      final adapter = KaydedenAdapter(200, ornekProfil);
      final profil = await ProfilService(apiIle(adapter)).getir();

      expect(adapter.sonIstek!.method, 'GET');
      expect(adapter.sonIstek!.path, '/api/profil');
      expect(profil.ogrenciNo, '23290067');
    });

    test('guncelle PUT ile kırpılmış alanları gönderir', () async {
      final adapter = KaydedenAdapter(200, ornekProfil);
      await ProfilService(apiIle(adapter)).guncelle(
        ad: ' İkram ',
        soyad: 'İrzayev ',
        ogrenciNo: ' 23290067',
      );

      expect(adapter.sonIstek!.method, 'PUT');
      expect(adapter.sonIstek!.data, {
        'ad': 'İkram',
        'soyad': 'İrzayev',
        'ogrenciNo': '23290067',
      });
    });

    test('guncelle 409 gelirse sunucunun mesajıyla hata fırlatır', () async {
      final adapter = KaydedenAdapter(409, {
        'mesaj': 'Bu öğrenci numarası başka bir hesapta kayıtlı.',
      });

      await expectLater(
        ProfilService(apiIle(adapter)).guncelle(
          ad: 'A',
          soyad: 'B',
          ogrenciNo: '12345678',
        ),
        throwsA(
          isA<ApiHatasi>()
              .having((h) => h.durumKodu, 'durumKodu', 409)
              .having((h) => h.mesaj, 'mesaj', 'Bu öğrenci numarası başka bir hesapta kayıtlı.'),
        ),
      );
    });

    test('sifreDegistir 400 gelirse "Mevcut şifre hatalı." mesajı', () async {
      final adapter = KaydedenAdapter(400, {'mesaj': 'Mevcut şifre hatalı.'});

      await expectLater(
        ProfilService(apiIle(adapter)).sifreDegistir(
          mevcutSifre: 'yanlis1',
          yeniSifre: 'yeni123',
        ),
        throwsA(isA<ApiHatasi>().having((h) => h.mesaj, 'mesaj', 'Mevcut şifre hatalı.')),
      );
      expect(adapter.sonIstek!.path, '/api/profil/sifre');
    });
  });

  test('Token\'lı istekte 401 gelirse oturumDustu çağrılır', () async {
    final api = apiIle(KaydedenAdapter(401, {}));
    var dustu = false;
    api.oturumDustu = () => dustu = true;
    api.tokenAyarla('suresi-dolmus-token');

    await expectLater(ProfilService(api).getir(), throwsA(isA<ApiHatasi>()));
    expect(dustu, isTrue);
  });

  testWidgets('Şifreler eşleşmezse uyarı gösterir, istek atmaz', (tester) async {
    final adapter = KaydedenAdapter(204, {});
    await tester.pumpWidget(
      Provider<ApiService>.value(
        value: apiIle(adapter),
        child: const MaterialApp(home: SifreDegistirScreen()),
      ),
    );

    final alanlar = find.byType(TextFormField);
    await tester.enterText(alanlar.at(0), 'eski123');
    await tester.enterText(alanlar.at(1), 'yeni123');
    await tester.enterText(alanlar.at(2), 'yeni124');
    await tester.tap(find.text('Şifreyi değiştir'));
    await tester.pump();

    expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
    expect(adapter.sonIstek, isNull);
  });
}
