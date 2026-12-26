import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ZekatEkrani extends StatefulWidget {
  const ZekatEkrani({super.key});

  @override
  State<ZekatEkrani> createState() => _ZekatEkraniState();
}

class _ZekatEkraniState extends State<ZekatEkrani> {
  final _nakitCtrl = TextEditingController();
  final _altinGramCtrl = TextEditingController();
  final _gramFiyatCtrl = TextEditingController(text: '6115');
  final _ticaretCtrl = TextEditingController();
  final _borcCtrl = TextEditingController();

  bool _fiyatYukleniyor = false;
  String _fiyatNotu = 'Güncel piyasa verileri çekiliyor...';
  double? _gumusFiyat;
  double? _usdFiyat;
  double? _eurFiyat;

  @override
  void initState() {
    super.initState();
    _canliAltinFiyatiCek();
  }

  double? _satisOku(Map<String, dynamic> data, List<String> anahtarlar) {
    for (final k in anahtarlar) {
      final item = data[k];
      if (item is Map<String, dynamic>) {
        final ham = (item['Satış'] ?? item['Alış'] ?? '').toString().trim();
        final temiz = ham
            .replaceAll(RegExp(r'[^0-9,\.]'), '')
            .replaceAll('.', '')
            .replaceAll(',', '.');
        final d = double.tryParse(temiz);
        if (d != null && d > 0) return d;
      }
    }
    return null;
  }

  Future<void> _canliAltinFiyatiCek() async {
    setState(() => _fiyatYukleniyor = true);
    final prefs = await SharedPreferences.getInstance();
    final cachedGram = prefs.getDouble('zekat_gram_altin_v1');
    final cachedGumus = prefs.getDouble('zekat_gumus_v1');
    final cachedUsd = prefs.getDouble('zekat_usd_v1');
    final cachedEur = prefs.getDouble('zekat_eur_v1');
    if (cachedGram != null && cachedGram > 500 && mounted) {
      _gramFiyatCtrl.text = cachedGram.round().toString();
      _gumusFiyat = cachedGumus;
      _usdFiyat = cachedUsd;
      _eurFiyat = cachedEur;
    }

    try {
      final resp = await http
          .get(
            Uri.parse('https://finans.truncgil.com/today.json'),
            headers: {'User-Agent': 'HuzurVaktiApp/4.3 (Aspar)'},
          )
          .timeout(const Duration(seconds: 7));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final gram = _satisOku(data, ['gram-altin', 'Gram Altın']);
        final gumus = _satisOku(data, ['gumus', 'Gümüş']);
        final usd = _satisOku(data, ['USD', 'usd']);
        final eur = _satisOku(data, ['EUR', 'eur']);

        if (gram != null && gram > 500 && mounted) {
          await prefs.setDouble('zekat_gram_altin_v1', gram);
          if (gumus != null) await prefs.setDouble('zekat_gumus_v1', gumus);
          if (usd != null) await prefs.setDouble('zekat_usd_v1', usd);
          if (eur != null) await prefs.setDouble('zekat_eur_v1', eur);
          setState(() {
            _gramFiyatCtrl.text = gram.round().toString();
            _gumusFiyat = gumus;
            _usdFiyat = usd;
            _eurFiyat = eur;
            _fiyatNotu = 'Canlı piyasa güncellendi (${_tlFormat(gram)} / gr)';
          });
          return;
        }
      }
    } catch (_) {
      // Yedek döviz/piyasa servisi
      try {
        final fx = await http
            .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
            .timeout(const Duration(seconds: 6));
        if (fx.statusCode == 200) {
          final body = jsonDecode(fx.body) as Map<String, dynamic>;
          final rates = body['rates'] as Map<String, dynamic>?;
          final tryRate = (rates?['TRY'] as num?)?.toDouble();
          final eurRate = (rates?['EUR'] as num?)?.toDouble();
          if (tryRate != null && mounted) {
            await prefs.setDouble('zekat_usd_v1', tryRate);
            final eurTry = (eurRate != null && eurRate > 0) ? tryRate / eurRate : null;
            if (eurTry != null) await prefs.setDouble('zekat_eur_v1', eurTry);
            setState(() {
              _usdFiyat = tryRate;
              _eurFiyat = eurTry;
              _fiyatNotu = 'Döviz kurları güncel; altın fiyatı önbellekten/elle.';
            });
          }
        }
      } catch (_) {}
    } finally {
      if (mounted) {
        setState(() {
          _fiyatYukleniyor = false;
          if (_fiyatNotu.contains('çekiliyor')) {
            _fiyatNotu = cachedGram != null
                ? 'Son kayıtlı piyasa fiyatı gösteriliyor; elle değiştirebilirsiniz.'
                : 'Çevrimdışı tahmini fiyat kullanılıyor; elle değiştirebilirsiniz.';
          }
        });
      }
    }
  }

  double _parse(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll('.', '').replaceAll(',', '.')) ??
      0.0;

  String _tlFormat(double deger) {
    final tam = deger.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < tam.length; i++) {
      final ters = tam.length - i;
      buf.write(tam[i]);
      if (ters > 1 && ters % 3 == 1) buf.write('.');
    }
    return '$buf ₺';
  }

  @override
  void dispose() {
    _nakitCtrl.dispose();
    _altinGramCtrl.dispose();
    _gramFiyatCtrl.dispose();
    _ticaretCtrl.dispose();
    _borcCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gramFiyat = _parse(_gramFiyatCtrl);
    final nisab = 80.18 * gramFiyat;
    final toplamVarlik = _parse(_nakitCtrl) +
        (_parse(_altinGramCtrl) * gramFiyat) +
        _parse(_ticaretCtrl);
    final netVarlik =
        (toplamVarlik - _parse(_borcCtrl)).clamp(0.0, double.infinity);
    final zekatGerekli = netVarlik >= nisab && nisab > 0;
    final zekatTutari = zekatGerekli ? netVarlik / 40.0 : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zekât Hesaplayıcı'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Canlı altın fiyatını yenile',
            onPressed: _fiyatYukleniyor ? null : _canliAltinFiyatiCek,
            icon: _fiyatYukleniyor
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0D5C4A), Color(0xFF052921)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFF0C75E).withValues(alpha: 0.55),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF062E25).withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'Hesaplanan Zekât Tutarı (%2,5)',
                  style: TextStyle(
                    color: Color(0xFFF6D97A),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    _tlFormat(zekatTutari),
                    key: ValueKey(zekatTutari.round()),
                    style: const TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    zekatGerekli
                        ? 'Net varlığınız (${_tlFormat(netVarlik)}) nisab sınırını aşıyor.'
                        : '80,18 gr altın nisab sınırı: ${_tlFormat(nisab)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.info_outline, size: 16, color: Color(0xFFF0C75E)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _fiyatNotu,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Alan(
            controller: _gramFiyatCtrl,
            etiket: 'Güncel 24 Ayar Gram Altın Fiyatı (TL)',
            prefix: const Icon(Icons.currency_lira, color: Color(0xFFF0C75E)),
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _nakitCtrl,
            etiket: 'Nakit Para ve Banka Mevduatı (TL)',
            prefix: const Icon(Icons.account_balance_wallet_outlined),
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _altinGramCtrl,
            etiket: 'Sahip Olunan Altın Miktarı (Gram)',
            prefix: Center(
              widthFactor: 1,
              child: Container(
                margin: const EdgeInsets.only(left: 10, right: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFF0C75E),
                    width: 1.1,
                  ),
                ),
                child: const Text(
                  '24K',
                  style: TextStyle(
                    color: Color(0xFFF0C75E),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            birim: 'gr',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _ticaretCtrl,
            etiket: 'Ticari Mal, Döviz ve Alacaklar (TL)',
            prefix: const Icon(Icons.store_outlined),
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _borcCtrl,
            etiket: 'Vadesi Gelen Borçlar (TL)',
            prefix: const Icon(Icons.remove_circle_outline),
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Bilgi: Zekât, temel ihtiyaçlar ve vadesi gelmiş borçlar düşüldükten sonra 80,18 gram altın (nisab) değerinde birikimi 1 kamerî yıl elinde bulunduran Müslümanlara kırkta bir (%2,5) oranında farzdır.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.5, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _Alan extends StatelessWidget {
  final TextEditingController controller;
  final String etiket;
  final Widget prefix;
  final String birim;
  final VoidCallback onChanged;

  const _Alan({
    required this.controller,
    required this.etiket,
    required this.prefix,
    required this.birim,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: etiket,
          prefixIcon: prefix,
          suffixText: birim,
          suffixStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}
