import 'package:flutter/material.dart';

class ZekatEkrani extends StatefulWidget {
  const ZekatEkrani({super.key});

  @override
  State<ZekatEkrani> createState() => _ZekatEkraniState();
}

class _ZekatEkraniState extends State<ZekatEkrani> {
  final _nakitCtrl = TextEditingController();
  final _altinGramCtrl = TextEditingController();
  final _gramFiyatCtrl = TextEditingController(text: '3500');
  final _ticaretCtrl = TextEditingController();
  final _borcCtrl = TextEditingController();

  double _parse(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0.0;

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
    final netVarlik = (toplamVarlik - _parse(_borcCtrl)).clamp(0.0, double.infinity);
    final zekatGerekli = netVarlik >= nisab && nisab > 0;
    final zekatTutari = zekatGerekli ? netVarlik / 40.0 : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Zekât Hesaplayıcı'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B5D4B), Color(0xFF062E25)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                const Text(
                  'Hesaplanan Zekât Tutarı (%2,5)',
                  style: TextStyle(color: Color(0xFFE8D5A3), fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  '${zekatTutari.toStringAsFixed(0)} TL',
                  style: const TextStyle(
                    color: Color(0xFFFFD54F),
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  zekatGerekli
                      ? 'Net varlığınız nisab sınırını aşıyor.'
                      : 'Net varlığınız 80,18 gr altın nisabının (${nisab.toStringAsFixed(0)} TL) altında.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Alan(
            controller: _gramFiyatCtrl,
            etiket: 'Güncel 24 Ayar Gram Altın Fiyatı (TL)',
            ikon: Icons.monetization_on_outlined,
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _nakitCtrl,
            etiket: 'Nakit Para ve Banka Mevduatı (TL)',
            ikon: Icons.account_balance_wallet_outlined,
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _altinGramCtrl,
            etiket: 'Sahip Olunan Altın Miktarı (Gram)',
            ikon: Icons.diamond_outlined,
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _ticaretCtrl,
            etiket: 'Ticari Mal, Döviz ve Alacaklar (TL)',
            ikon: Icons.store_outlined,
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _borcCtrl,
            etiket: 'Vadesi Gelen Borçlar (TL)',
            ikon: Icons.remove_circle_outline,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Bilgi: Zekât, temel ihtiyaçlar ve borçlar düşüldükten sonra 80,18 gram altın değerinde (nisab) birikimi 1 kamerî yıl elinde bulunduran Müslümanlara 1/40 (%2,5) oranında farzdır.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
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
  final IconData ikon;
  final VoidCallback onChanged;

  const _Alan({
    required this.controller,
    required this.etiket,
    required this.ikon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: etiket,
          prefixIcon: Icon(ikon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}
