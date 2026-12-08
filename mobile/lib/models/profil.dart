/// GET /api/profil cevabı.
class Profil {
  final String email;
  final String ad;
  final String soyad;
  final String? ogrenciNo;
  final DateTime kayitTarihi;
  final List<String> roller;
  final RezervasyonOzeti ozet;

  const Profil({
    required this.email,
    required this.ad,
    required this.soyad,
    required this.ogrenciNo,
    required this.kayitTarihi,
    required this.roller,
    required this.ozet,
  });

  String get adSoyad => '$ad $soyad';

  bool get yoneticiMi => roller.contains('Yonetici');

  factory Profil.fromJson(Map<String, dynamic> json) {
    return Profil(
      email: json['email'] as String? ?? '',
      ad: json['ad'] as String? ?? '',
      soyad: json['soyad'] as String? ?? '',
      ogrenciNo: json['ogrenciNo'] as String?,
      kayitTarihi: DateTime.parse(json['kayitTarihi'] as String),
      roller: (json['roller'] as List<dynamic>? ?? [])
          .map((r) => r.toString())
          .toList(),
      ozet: RezervasyonOzeti.fromJson(
        json['ozet'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class RezervasyonOzeti {
  final int toplam;
  final int yaklasan;
  final int tamamlanan;
  final int gelinmeyen;
  final int iptal;

  const RezervasyonOzeti({
    required this.toplam,
    required this.yaklasan,
    required this.tamamlanan,
    required this.gelinmeyen,
    required this.iptal,
  });

  factory RezervasyonOzeti.fromJson(Map<String, dynamic> json) {
    return RezervasyonOzeti(
      toplam: json['toplam'] as int? ?? 0,
      yaklasan: json['yaklasan'] as int? ?? 0,
      tamamlanan: json['tamamlanan'] as int? ?? 0,
      gelinmeyen: json['gelinmeyen'] as int? ?? 0,
      iptal: json['iptal'] as int? ?? 0,
    );
  }
}

/// Form kuralları API'deki ProfilGuncelleDto ve Identity şifre ayarlarıyla aynı.
/// Hata yoksa null, varsa ekranda gösterilecek mesajı döner.
abstract final class ProfilDogrulama {
  static final _ogrenciNoDeseni = RegExp(r'^\d{8,11}$');

  static String? ad(String? deger) => _isim(deger, 'Ad');

  static String? soyad(String? deger) => _isim(deger, 'Soyad');

  static String? _isim(String? deger, String alan) {
    final metin = deger?.trim() ?? '';
    if (metin.isEmpty) return '$alan zorunludur.';
    if (metin.length > 50) return '$alan en fazla 50 karakter olabilir.';
    return null;
  }

  static String? ogrenciNo(String? deger) {
    final metin = deger?.trim() ?? '';
    if (metin.isEmpty) return 'Öğrenci numarası zorunludur.';
    if (!_ogrenciNoDeseni.hasMatch(metin)) {
      return 'Öğrenci numarası 8–11 haneli bir sayı olmalıdır.';
    }
    return null;
  }

  static String? yeniSifre(String? deger) {
    final sifre = deger ?? '';
    if (sifre.length < 6) return 'Şifre en az 6 karakter olmalıdır.';
    if (!sifre.contains(RegExp(r'\d'))) return 'Şifre en az bir rakam içermelidir.';
    if (!sifre.contains(RegExp(r'[a-zçğıöşü]'))) {
      return 'Şifre en az bir küçük harf içermelidir.';
    }
    return null;
  }

  static String? sifreTekrar(String? tekrar, String yeniSifre) {
    if ((tekrar ?? '').isEmpty) return 'Yeni şifreyi tekrar girin.';
    if (tekrar != yeniSifre) return 'Şifreler eşleşmiyor.';
    return null;
  }
}
