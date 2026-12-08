import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profil.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/profil_service.dart';

/// Ad, soyad ve öğrenci numarasını düzenler. Başarılıysa güncel profille kapanır.
class ProfilDuzenleScreen extends StatefulWidget {
  const ProfilDuzenleScreen({super.key, required this.profil});

  final Profil profil;

  @override
  State<ProfilDuzenleScreen> createState() => _ProfilDuzenleScreenState();
}

class _ProfilDuzenleScreenState extends State<ProfilDuzenleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ad;
  late final TextEditingController _soyad;
  late final TextEditingController _ogrenciNo;
  bool _kaydediliyor = false;

  @override
  void initState() {
    super.initState();
    _ad = TextEditingController(text: widget.profil.ad);
    _soyad = TextEditingController(text: widget.profil.soyad);
    _ogrenciNo = TextEditingController(text: widget.profil.ogrenciNo ?? '');
  }

  @override
  void dispose() {
    _ad.dispose();
    _soyad.dispose();
    _ogrenciNo.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _kaydediliyor = true);
    final servis = ProfilService(context.read<ApiService>());
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final guncel = await servis.guncelle(
        ad: _ad.text,
        soyad: _soyad.text,
        ogrenciNo: _ogrenciNo.text,
      );
      await auth.adSoyadGuncelle(guncel.adSoyad);
      messenger.showSnackBar(
        const SnackBar(content: Text('Bilgileriniz güncellendi.')),
      );
      navigator.pop(guncel);
    } catch (e) {
      // Ör. 409: öğrenci numarası başka hesapta.
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bilgileri Düzenle')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              initialValue: widget.profil.email,
              decoration: const InputDecoration(
                labelText: 'E-posta',
                helperText: 'E-posta giriş adınız olduğu için değiştirilemez.',
              ),
              enabled: false,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ad,
              decoration: const InputDecoration(labelText: 'Ad'),
              textInputAction: TextInputAction.next,
              validator: ProfilDogrulama.ad,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _soyad,
              decoration: const InputDecoration(labelText: 'Soyad'),
              textInputAction: TextInputAction.next,
              validator: ProfilDogrulama.soyad,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ogrenciNo,
              decoration: const InputDecoration(labelText: 'Öğrenci No'),
              keyboardType: TextInputType.number,
              validator: ProfilDogrulama.ogrenciNo,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _kaydediliyor ? null : _kaydet,
              child: _kaydediliyor
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
