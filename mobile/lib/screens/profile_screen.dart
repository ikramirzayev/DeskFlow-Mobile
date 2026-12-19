import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profil.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/profil_service.dart';
import 'profil_duzenle_screen.dart';
import 'sifre_degistir_screen.dart';

/// Profil sekmesi: bilgiler ve rezervasyon özeti GET /api/profil isteğinden gelir.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfilService _servis;
  Profil? _profil;
  String? _hata;
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _servis = ProfilService(context.read<ApiService>());
    _yukle();
  }

  Future<void> _yukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final profil = await _servis.getir();
      if (!mounted) return;
      setState(() => _profil = profil);
    } catch (e) {
      if (!mounted) return;
      setState(() => _hata = e.toString());
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  /// Bu iki ekran sadece profilden açıldığı için router yerine Navigator kullanıyoruz.
  Future<void> _duzenle() async {
    final profil = _profil;
    if (profil == null) return;
    final guncel = await Navigator.of(context).push<Profil>(
      MaterialPageRoute(builder: (_) => ProfilDuzenleScreen(profil: profil)),
    );
    if (guncel != null && mounted) setState(() => _profil = guncel);
  }

  Future<void> _sifreDegistir() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SifreDegistirScreen()),
    );
  }

  Future<void> _cikisYap() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış yap'),
        content: const Text('Oturumu kapatmak istediğine emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
    if (onay != true || !mounted) return;
    await context.read<AuthProvider>().cikis();
  }

  @override
  Widget build(BuildContext context) {
    final oturum = context.watch<AuthProvider>().oturum;
    final profil = _profil;

    // API'ye ulaşılamazsa cihazdaki oturum bilgisiyle devam ederiz.
    final adSoyad = profil?.adSoyad ?? oturum?.adSoyad ?? '';
    final email = profil?.email ?? oturum?.email ?? '';
    final yonetici = profil?.yoneticiMi ?? oturum?.yoneticiMi ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: _yukleniyor && profil == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _yukle,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const CircleAvatar(
                    radius: 40,
                    child: Icon(Icons.person, size: 40),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    adSoyad,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Chip(
                      label: Text(yonetici ? 'Yönetici' : 'Öğrenci'),
                      avatar: Icon(
                        yonetici ? Icons.admin_panel_settings : Icons.school,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('E-posta'),
                    subtitle: Text(email),
                  ),
                  if (profil?.ogrenciNo case final no? when no.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: const Text('Öğrenci No'),
                      subtitle: Text(no),
                    ),
                  if (profil != null) ...[
                    const SizedBox(height: 8),
                    _OzetKartlari(ozet: profil.ozet),
                  ],
                  if (_hata != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _hata!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (_hata != null)
                    TextButton(
                      onPressed: _yukle,
                      child: const Text('Tekrar dene'),
                    ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: profil == null ? null : _duzenle,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Bilgileri Düzenle'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _sifreDegistir,
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Şifre Değiştir'),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _cikisYap,
                    icon: const Icon(Icons.logout),
                    label: const Text('Çıkış Yap'),
                  ),
                ],
              ),
            ),
    );
  }
}

class _OzetKartlari extends StatelessWidget {
  const _OzetKartlari({required this.ozet});

  final RezervasyonOzeti ozet;

  @override
  Widget build(BuildContext context) {
    final kartlar = [
      ('Toplam', ozet.toplam),
      ('Yaklaşan', ozet.yaklasan),
      ('Tamamlanan', ozet.tamamlanan),
      ('Gelinmeyen', ozet.gelinmeyen),
    ];

    return Row(
      children: [
        for (final (baslik, sayi) in kartlar)
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Text(
                      '$sayi',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(baslik, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
