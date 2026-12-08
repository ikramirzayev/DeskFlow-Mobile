import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/salon.dart';
import '../services/api_service.dart';

import 'package:go_router/go_router.dart';

import '../core/router.dart';

class BosMasaAraScreen extends StatefulWidget {
  const BosMasaAraScreen({super.key});

  @override
  State<BosMasaAraScreen> createState() => _BosMasaAraScreenState();
}

class _BosMasaAraScreenState extends State<BosMasaAraScreen> {
  DateTime _tarih = DateTime.now();
  TimeOfDay _baslangic = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _bitis = const TimeOfDay(hour: 12, minute: 0);
  List<Salon> _salonlar = [];
  int? _salonId; // null = tüm salonlar
  bool _prizli = false;
  bool _sessiz = false;
  List<dynamic>? _sonuclar; // null = henüz arama yapılmadı
  bool _araniyor = false;
  String? _hata;
  (DateTime, DateTime)? _arananSaatler;

  @override
  void initState() {
    super.initState();
    _salonlariYukle();
  }

  Future<void> _salonlariYukle() async {
    try {
      final cevap = await context.read<ApiService>().dio.get('/api/salonlar');
      final liste = (cevap.data as List<dynamic>)
          .map((e) => Salon.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() => _salonlar = liste);
    } catch (_) {
      // Salon listesi gelmezse "Tüm salonlar" ile arama yine yapılabilir.
    }
  }

  Future<void> _tarihSec() async {
    final bugun = DateTime.now();
    final secilen = await showDatePicker(
      context: context,
      initialDate: _tarih,
      firstDate: bugun,
      lastDate: bugun.add(const Duration(days: 7)),
    );
    if (secilen != null) setState(() => _tarih = secilen);
  }

  Future<void> _saatSec({required bool baslangicMi}) async {
    final secilen = await showTimePicker(
      context: context,
      initialTime: baslangicMi ? _baslangic : _bitis,
    );
    if (secilen == null) return;
    setState(() {
      if (baslangicMi) {
        _baslangic = secilen;
      } else {
        _bitis = secilen;
      }
    });
  }

  String _iki(int n) => n.toString().padLeft(2, '0');

  Future<void> _ara() async {
    setState(() {
      _araniyor = true;
      _hata = null;
      _sonuclar = null;
    });
    DateTime an(TimeOfDay s) =>
        DateTime(_tarih.year, _tarih.month, _tarih.day, s.hour, s.minute);
    _arananSaatler = (an(_baslangic), an(_bitis));
    try {
      final cevap = await context.read<ApiService>().dio.get(
        '/api/masalar/bos',
        queryParameters: {
          'tarih': '${_tarih.year}-${_iki(_tarih.month)}-${_iki(_tarih.day)}',
          'baslangic': '${_iki(_baslangic.hour)}:${_iki(_baslangic.minute)}',
          'bitis': '${_iki(_bitis.hour)}:${_iki(_bitis.minute)}',
          if (_salonId != null) 'salonId': _salonId,
          if (_prizli) 'prizli': true,
          if (_sessiz) 'sessiz': true,
        },
      );
      if (mounted) setState(() => _sonuclar = cevap.data as List<dynamic>);
    } catch (e) {
      if (mounted) setState(() => _hata = ApiService.hataCevir(e).mesaj);
    } finally {
      if (mounted) setState(() => _araniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Boş Masa Ara')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Tarih'),
            subtitle: Text('${_tarih.day}.${_tarih.month}.${_tarih.year}'),
            onTap: _tarihSec,
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Başlangıç'),
            subtitle: Text(_baslangic.format(context)),
            onTap: () => _saatSec(baslangicMi: true),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Bitiş'),
            subtitle: Text(_bitis.format(context)),
            onTap: () => _saatSec(baslangicMi: false),
          ),
          DropdownButton<int?>(
            value: _salonId,
            isExpanded: true,
            items: [
              const DropdownMenuItem(value: null, child: Text('Tüm salonlar')),
              for (final salon in _salonlar)
                DropdownMenuItem(value: salon.id, child: Text(salon.ad)),
            ],
            onChanged: (deger) => setState(() => _salonId = deger),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('Prizli'),
                selected: _prizli,
                onSelected: (v) => setState(() => _prizli = v),
              ),
              FilterChip(
                label: const Text('Sessiz'),
                selected: _sessiz,
                onSelected: (v) => setState(() => _sessiz = v),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _araniyor ? null : _ara,
            child: const Text('Ara'),
          ),
          const SizedBox(height: 16),
          if (_araniyor) const Center(child: CircularProgressIndicator()),
          if (_hata != null) Text(_hata!),
          if (_sonuclar != null && _sonuclar!.isEmpty)
            const Text('Bu saatte boş masa yok, saati değiştirin.'),
          for (final masa in _sonuclar ?? [])
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_seat),
                title: Text('Masa ${masa['masaNo']}'),
                subtitle: Text(
                  '${masa['salonAd']} · Kat ${masa['kat']}'
                  '${masa['prizliMi'] == true ? ' · Prizli' : ''}'
                  '${masa['sessizBolgeMi'] == true ? ' · Sessiz' : ''}',
                ),
                onTap: () => context.push(
                  Adresler.rezervasyonOlustur(masa['id'] as int),
                  extra: _arananSaatler,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
