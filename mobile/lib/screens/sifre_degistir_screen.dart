import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/profil.dart';
import '../services/api_service.dart';
import '../services/profil_service.dart';

class SifreDegistirScreen extends StatefulWidget {
  const SifreDegistirScreen({super.key});

  @override
  State<SifreDegistirScreen> createState() => _SifreDegistirScreenState();
}

class _SifreDegistirScreenState extends State<SifreDegistirScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mevcut = TextEditingController();
  final _yeni = TextEditingController();
  final _tekrar = TextEditingController();
  bool _sifreleriGoster = false;
  bool _kaydediliyor = false;

  @override
  void dispose() {
    _mevcut.dispose();
    _yeni.dispose();
    _tekrar.dispose();
    super.dispose();
  }

  Future<void> _degistir() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _kaydediliyor = true);
    final servis = ProfilService(context.read<ApiService>());
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await servis.sifreDegistir(
        mevcutSifre: _mevcut.text,
        yeniSifre: _yeni.text,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Şifreniz değiştirildi.')),
      );
      navigator.pop();
    } catch (e) {
      // Ör. 400: "Mevcut şifre hatalı."
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Şifre Değiştir')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _mevcut,
              obscureText: !_sifreleriGoster,
              decoration: const InputDecoration(labelText: 'Mevcut şifre'),
              textInputAction: TextInputAction.next,
              validator: (d) =>
                  (d ?? '').isEmpty ? 'Mevcut şifrenizi girin.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _yeni,
              obscureText: !_sifreleriGoster,
              decoration: const InputDecoration(
                labelText: 'Yeni şifre',
                helperText: 'En az 6 karakter, bir rakam ve bir küçük harf.',
              ),
              textInputAction: TextInputAction.next,
              validator: ProfilDogrulama.yeniSifre,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tekrar,
              obscureText: !_sifreleriGoster,
              decoration: const InputDecoration(labelText: 'Yeni şifre (tekrar)'),
              validator: (d) => ProfilDogrulama.sifreTekrar(d, _yeni.text),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _sifreleriGoster,
              onChanged: (d) => setState(() => _sifreleriGoster = d ?? false),
              title: const Text('Şifreleri göster'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _kaydediliyor ? null : _degistir,
              child: _kaydediliyor
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Şifreyi değiştir'),
            ),
          ],
        ),
      ),
    );
  }
}
