/// GET /api/raporlar/ozet cevabı (yönetici raporu).
class RaporOzeti {
  final int gun;
  final int toplamRezervasyon;
  final double gelmemeOrani;
  final int gelmeyenSayisi;
  final String enYogunSaat;
  final List<GunlukSayi> gunlukSayilar;
  final List<SalonSayi> salonDagilimi;

  const RaporOzeti({
    required this.gun,
    required this.toplamRezervasyon,
    required this.gelmemeOrani,
    required this.gelmeyenSayisi,
    required this.enYogunSaat,
    required this.gunlukSayilar,
    required this.salonDagilimi,
  });

  factory RaporOzeti.fromJson(Map<String, dynamic> json) {
    return RaporOzeti(
      gun: json['gun'] as int? ?? 0,
      toplamRezervasyon: json['toplamRezervasyon'] as int? ?? 0,
      gelmemeOrani: (json['gelmemeOrani'] as num?)?.toDouble() ?? 0,
      gelmeyenSayisi: json['gelmeyenSayisi'] as int? ?? 0,
      enYogunSaat: json['enYogunSaat'] as String? ?? '-',
      gunlukSayilar: (json['gunlukSayilar'] as List<dynamic>? ?? [])
          .map((e) => GunlukSayi.fromJson(e as Map<String, dynamic>))
          .toList(),
      salonDagilimi: (json['salonDagilimi'] as List<dynamic>? ?? [])
          .map((e) => SalonSayi.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class GunlukSayi {
  /// "yyyy-MM-dd"
  final String tarih;
  final int sayi;

  const GunlukSayi({required this.tarih, required this.sayi});

  factory GunlukSayi.fromJson(Map<String, dynamic> json) => GunlukSayi(
        tarih: json['tarih'] as String? ?? '',
        sayi: json['sayi'] as int? ?? 0,
      );

  /// "2026-12-07" -> "07.12"
  String get kisaTarih {
    final parcalar = tarih.split('-');
    if (parcalar.length != 3) return tarih;
    return '${parcalar[2]}.${parcalar[1]}';
  }
}

class SalonSayi {
  final int salonId;
  final String salonAd;
  final int sayi;

  const SalonSayi({
    required this.salonId,
    required this.salonAd,
    required this.sayi,
  });

  factory SalonSayi.fromJson(Map<String, dynamic> json) => SalonSayi(
        salonId: json['salonId'] as int? ?? 0,
        salonAd: json['salonAd'] as String? ?? '',
        sayi: json['sayi'] as int? ?? 0,
      );
}
