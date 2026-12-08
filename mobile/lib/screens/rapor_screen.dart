import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/rapor_ozeti.dart';
import '../services/api_service.dart';
import '../services/rapor_service.dart';

/// Yönetici raporu: günlük sayılar, salon dağılımı, gelmeme oranı ve en yoğun saat.
/// Grafikler için paket kullanılmaz; çubuklar LinearProgressIndicator ile çizilir.
class RaporScreen extends StatefulWidget {
  const RaporScreen({super.key});

  @override
  State<RaporScreen> createState() => _RaporScreenState();
}

class _RaporScreenState extends State<RaporScreen> {
  static const _gunSecenekleri = [7, 14, 30];

  late final RaporService _servis;
  int _gun = 7;
  RaporOzeti? _ozet;
  bool _yukleniyor = true;
  String? _hata;

  @override
  void initState() {
    super.initState();
    _servis = RaporService(context.read<ApiService>());
    _yukle();
  }

  Future<void> _yukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final ozet = await _servis.ozet(gun: _gun);
      if (!mounted) return;
      setState(() => _ozet = ozet);
    } catch (e) {
      if (!mounted) return;
      setState(() => _hata = e.toString());
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Raporlar')),
      body: _govde(),
    );
  }

  Widget _govde() {
    if (_yukleniyor && _ozet == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hata != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_hata!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _yukle, child: const Text('Tekrar dene')),
            ],
          ),
        ),
      );
    }

    final ozet = _ozet!;
    return RefreshIndicator(
      onRefresh: _yukle,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final gun in _gunSecenekleri)
                ChoiceChip(
                  label: Text('Son $gun gün'),
                  selected: _gun == gun,
                  onSelected: (_) {
                    setState(() => _gun = gun);
                    _yukle();
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _KartDegeri(
                  deger: '%${_oranMetni(ozet.gelmemeOrani)}',
                  etiket: 'Gelmeme oranı\n(${ozet.gelmeyenSayisi} kişi gelmedi)',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KartDegeri(
                  deger: ozet.enYogunSaat,
                  etiket: 'En yoğun saat',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _KartDegeri(
            deger: '${ozet.toplamRezervasyon}',
            etiket: 'Toplam rezervasyon (iptal hariç)',
          ),
          const SizedBox(height: 24),
          Text('Günlük rezervasyon', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _Cubuklar(
            satirlar: [
              for (final g in ozet.gunlukSayilar) (g.kisaTarih, g.sayi),
            ],
          ),
          const SizedBox(height: 24),
          Text('Salon dağılımı', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _Cubuklar(
            satirlar: [
              for (final s in ozet.salonDagilimi) (s.salonAd, s.sayi),
            ],
          ),
        ],
      ),
    );
  }

  /// 12.0 -> "12", 12.5 -> "12.5"
  static String _oranMetni(double oran) =>
      oran == oran.roundToDouble() ? oran.toStringAsFixed(0) : oran.toStringAsFixed(1);
}

class _KartDegeri extends StatelessWidget {
  final String deger;
  final String etiket;

  const _KartDegeri({required this.deger, required this.etiket});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(deger, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(etiket, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// (etiket, sayı) satırlarını yatay çubuklarla gösterir. En büyük sayı tam dolu çubuktur.
class _Cubuklar extends StatelessWidget {
  final List<(String, int)> satirlar;

  const _Cubuklar({required this.satirlar});

  @override
  Widget build(BuildContext context) {
    if (satirlar.isEmpty) {
      return const Text('Veri yok.');
    }
    final enBuyuk = satirlar.map((s) => s.$2).fold<int>(0, (a, b) => b > a ? b : a);

    return Column(
      children: [
        for (final (etiket, sayi) in satirlar)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(etiket, overflow: TextOverflow.ellipsis),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: enBuyuk == 0 ? 0 : sayi / enBuyuk,
                    minHeight: 12,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text('$sayi', textAlign: TextAlign.end),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
