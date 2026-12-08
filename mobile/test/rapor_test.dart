import 'package:flutter_test/flutter_test.dart';

import 'package:deskflow_mobile/models/rapor_ozeti.dart';

void main() {
  group('RaporOzeti.fromJson', () {
    test('API cevabını doğru okur', () {
      final ozet = RaporOzeti.fromJson({
        'gun': 7,
        'toplamRezervasyon': 12,
        'gelmemeOrani': 12.5,
        'gelmeyenSayisi': 2,
        'enYogunSaat': '14:00 – 15:00',
        'gunlukSayilar': [
          {'tarih': '2026-12-07', 'sayi': 3},
        ],
        'salonDagilimi': [
          {'salonId': 1, 'salonAd': 'Sessiz Salon', 'sayi': 9},
        ],
      });

      expect(ozet.gun, 7);
      expect(ozet.toplamRezervasyon, 12);
      expect(ozet.gelmemeOrani, 12.5);
      expect(ozet.gelmeyenSayisi, 2);
      expect(ozet.enYogunSaat, '14:00 – 15:00');
      expect(ozet.gunlukSayilar.single.sayi, 3);
      expect(ozet.gunlukSayilar.single.kisaTarih, '07.12');
      expect(ozet.salonDagilimi.single.salonAd, 'Sessiz Salon');
    });

    test('eksik alanlarda varsayılan değerler kullanılır', () {
      final ozet = RaporOzeti.fromJson({});

      expect(ozet.toplamRezervasyon, 0);
      expect(ozet.gelmemeOrani, 0);
      expect(ozet.enYogunSaat, '-');
      expect(ozet.gunlukSayilar, isEmpty);
      expect(ozet.salonDagilimi, isEmpty);
    });
  });
}
