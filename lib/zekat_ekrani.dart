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
      appBar: AppBar(title: const Text('Zekât Hesaplayıcı'), centerTitle: true),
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
                color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF062E25).withValues(alpha: 0.25),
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
                    color: Color(0xFFE8D5A3),
                    fontSize: 13,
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
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    zekatGerekli
                        ? 'Net varlığınız (${_tlFormat(netVarlik)}) nisab sınırını aşıyor.'
                        : 'Net varlığınız 80,18 gr altın nisabının (${_tlFormat(nisab)}) altında.',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Alan(
            controller: _gramFiyatCtrl,
            etiket: 'Güncel 24 Ayar Gram Altın Fiyatı (TL)',
            ikon: Icons.currency_lira,
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _nakitCtrl,
            etiket: 'Nakit Para ve Banka Mevduatı (TL)',
            ikon: Icons.account_balance_wallet_outlined,
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _altinGramCtrl,
            etiket: 'Sahip Olunan Altın Miktarı (Gram)',
            ikon: Icons.diamond_outlined,
            birim: 'gr',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _ticaretCtrl,
            etiket: 'Ticari Mal, Döviz ve Alacaklar (TL)',
            ikon: Icons.store_outlined,
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          _Alan(
            controller: _borcCtrl,
            etiket: 'Vadesi Gelen Borçlar (TL)',
            ikon: Icons.remove_circle_outline,
            birim: '₺',
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Bilgi: Zekât, temel ihtiyaçlar ve vadesi gelmiş borçlar düşüldükten sonra 80,18 gram altın (nisab) değerinde birikimi 1 kamerî yıl elinde bulunduran Müslümanlara kırkta bir (%2,5) oranında farzdır.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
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
  final String birim;
  final VoidCallback onChanged;

  const _Alan({
    required this.controller,
    required this.etiket,
    required this.ikon,
    required this.birim,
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
          suffixText: birim,
          suffixStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}
