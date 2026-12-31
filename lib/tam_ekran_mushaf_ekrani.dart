import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'kitap_mushaf_widget.dart';
import 'kuran_gelismis_servisi.dart';
import 'sure_isimleri.dart';
import 'tecvid_parser.dart';

class _TamSayfaAyet {
  final int globalNo;
  final int sureNo;
  final int ayetNo;
  final int cuzNo;
  final String tecvidliArapca;

  const _TamSayfaAyet({
    required this.globalNo,
    required this.sureNo,
    required this.ayetNo,
    required this.cuzNo,
    required this.tecvidliArapca,
  });
}

/// Gerçek basılı Kur'an-ı Kerim gibi tam ekran, kenardan kenara 604 sayfalık
/// sağdan sola çevrilebilir Mushaf Kitap Modu.
/// Sayfaya dokununca üst/alt çubuklar gizlenir veya açılır.
class TamEkranMushafEkrani extends StatefulWidget {
  final int baslangicSayfa;
  final double yaziBoyutu;
  final bool tecvidRenkli;
  final String kariKodu;

  const TamEkranMushafEkrani({
    super.key,
    required this.baslangicSayfa,
    required this.yaziBoyutu,
    required this.tecvidRenkli,
    required this.kariKodu,
  });

  @override
  State<TamEkranMushafEkrani> createState() => _TamEkranMushafEkraniState();
}

class _TamEkranMushafEkraniState extends State<TamEkranMushafEkrani> {
  late final PageController _pageCtrl;
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  final Map<int, List<_TamSayfaAyet>> _sayfaCache = {};
  final Set<int> _yuklenenler = {};

  late int _mevcutSayfa;
  late double _yaziBoyutu;
  late bool _tecvidRenkli;
  bool _beyazKagit = true;
  int? _ayracSayfa;
  bool _kontrollerGorunur = false;
  int? _calanIndex;

  @override
  void initState() {
    super.initState();
    _mevcutSayfa = widget.baslangicSayfa.clamp(1, 604);
    _yaziBoyutu = widget.yaziBoyutu;
    _tecvidRenkli = widget.tecvidRenkli;
    _pageCtrl = PageController(initialPage: _mevcutSayfa - 1);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _ayracYukle();
    _sayfaYukle(_mevcutSayfa);
    if (_mevcutSayfa < 604) _sayfaYukle(_mevcutSayfa + 1);
    if (_mevcutSayfa > 1) _sayfaYukle(_mevcutSayfa - 1);

    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (!mounted || _calanIndex == null) return;
      final liste = _sayfaCache[_mevcutSayfa] ?? const [];
      final sonraki = _calanIndex! + 1;
      if (sonraki < liste.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _bitisSub?.cancel();
    _player.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _sayfaYukle(int sayfa) async {
    if (_sayfaCache.containsKey(sayfa) || _yuklenenler.contains(sayfa)) return;
    _yuklenenler.add(sayfa);
    try {
      final res = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/page/$sayfa/quran-tajweed'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];
        final ayahs = (data['ayahs'] as List<dynamic>? ?? []);
        final liste = ayahs.map((a) {
          final surah = a['surah'] as Map<String, dynamic>? ?? {};
          return _TamSayfaAyet(
            globalNo: a['number'] as int? ?? 1,
            sureNo: surah['number'] as int? ?? 1,
            ayetNo: a['numberInSurah'] as int? ?? 1,
            cuzNo: a['juz'] as int? ?? 1,
            tecvidliArapca: a['text'] as String? ?? '',
          );
        }).toList();
        if (mounted) {
          setState(() => _sayfaCache[sayfa] = liste);
        }
      }
    } catch (_) {
    } finally {
      _yuklenenler.remove(sayfa);
    }
  }

  Future<void> _ayracYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitli = prefs.getInt('mushaf_ayrac_sayfa_v1');
    final beyaz = prefs.getBool('mushaf_beyaz_kagit_v1') ?? true;
    if (mounted) {
      setState(() {
        _ayracSayfa = kayitli;
        _beyazKagit = beyaz;
      });
    }
  }

  Future<void> _ayracDegistir(int sayfa) async {
    final prefs = await SharedPreferences.getInstance();
    final yeni = _ayracSayfa == sayfa ? null : sayfa;
    if (yeni == null) {
      await prefs.remove('mushaf_ayrac_sayfa_v1');
    } else {
      await prefs.setInt('mushaf_ayrac_sayfa_v1', yeni);
    }
    if (mounted) {
      setState(() => _ayracSayfa = yeni);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            yeni == null
                ? 'Sayfa ayracı kaldırıldı.'
                : 'Sayfa $yeni ayraç olarak kaydedildi.',
          ),
        ),
      );
    }
  }

  Future<void> _kagitRengiDegistir() async {
    final prefs = await SharedPreferences.getInstance();
    final yeni = !_beyazKagit;
    await prefs.setBool('mushaf_beyaz_kagit_v1', yeni);
    if (mounted) setState(() => _beyazKagit = yeni);
  }

  void _sayfayaAtla(int hedef) {
    final s = hedef.clamp(1, 604);
    if (s == _mevcutSayfa) return;
    _pageCtrl.animateToPage(
      s - 1,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _sayfaKaydet(int sayfa) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('mushaf_son_sayfa', sayfa);
  }

  Future<void> _indeksiCal(int idx) async {
    final liste = _sayfaCache[_mevcutSayfa];
    if (liste == null || idx < 0 || idx >= liste.length) return;
    if (mounted) setState(() => _calanIndex = idx);
    try {
      await kariSesOynat(_player, widget.kariKodu, liste[idx].globalNo);
    } catch (_) {
      if (mounted) setState(() => _calanIndex = null);
    }
  }

  Future<void> _durdur() async {
    await _player.stop();
    if (mounted) setState(() => _calanIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final arka = _beyazKagit
        ? const Color(0xFFFFFFFF)
        : (koyu ? const Color(0xFF0A100E) : const Color(0xFFF3E7C9));

    return Scaffold(
      backgroundColor: arka,
      body: Stack(
        children: [
          // Tam Ekran Kitap Sayfası — Arapça Mushaf yönünde (reverse: true)
          GestureDetector(
            onTap: () =>
                setState(() => _kontrollerGorunur = !_kontrollerGorunur),
            child: PageView.builder(
              controller: _pageCtrl,
              reverse: true,
              itemCount: 604,
              onPageChanged: (idx) {
                final yeniSayfa = idx + 1;
                _durdur();
                setState(() => _mevcutSayfa = yeniSayfa);
                _sayfaKaydet(yeniSayfa);
                _sayfaYukle(yeniSayfa);
                if (yeniSayfa < 604) _sayfaYukle(yeniSayfa + 1);
                if (yeniSayfa > 1) _sayfaYukle(yeniSayfa - 1);
              },
              itemBuilder: (context, idx) {
                final sayfaNo = idx + 1;
                final ayetler = _sayfaCache[sayfaNo];
                if (ayetler == null) {
                  _sayfaYukle(sayfaNo);
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }
                final ilkSure = ayetler.isNotEmpty
                    ? sureTurkceAdi(ayetler.first.sureNo)
                    : "Kur'an-ı Kerim";
                final cuz = ayetler.isNotEmpty ? ayetler.first.cuzNo : 1;

                Widget sayfaIcerik = SafeArea(
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.only(top: _kontrollerGorunur ? 54 : 0),
                    child: KitapMushafSayfasi(
                    ayetler: ayetler
                        .map(
                          (a) => KitapAyetVerisi(
                            sureNo: a.sureNo,
                            sureAdi: sureTurkceAdi(a.sureNo),
                            ayetNo: a.ayetNo,
                            tecvidliArapca: a.tecvidliArapca,
                          ),
                        )
                        .toList(),
                    ustSolBaslik: '$cuz. Cüz',
                    ustSagBaslik: '$ilkSure Suresi',
                    altSayfaEtiketi: 'Sayfa $sayfaNo / 604',
                    yaziBoyutu: _yaziBoyutu,
                    tecvidRenkli: _tecvidRenkli,
                    beyazKagit: _beyazKagit,
                    ayracAktif: _ayracSayfa == sayfaNo,
                    onAyracDokun: () => _ayracDegistir(sayfaNo),
                    calanIndex: sayfaNo == _mevcutSayfa ? _calanIndex : null,
                    player: _player,
                    onAyetDokun: _indeksiCal,
                  ),
                ),
                );
                return AnimatedBuilder(
                  animation: _pageCtrl,
                  child: sayfaIcerik,
                  builder: (context, child) {
                    double delta = 0;
                    if (_pageCtrl.hasClients && _pageCtrl.position.haveDimensions) {
                      delta = (_pageCtrl.page ?? (_mevcutSayfa - 1).toDouble()) - idx;
                    }
                    final clamped = delta.clamp(-1.0, 1.0);
                    final aci = clamped * 0.42;
                    final olcek = 1.0 - (clamped.abs() * 0.05);
                    final golgeOpak = (clamped.abs() * 0.28).clamp(0.0, 0.28);
                    return Transform(
                      alignment: clamped >= 0
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0014)
                        ..rotateY(aci)
                        ..scale(olcek),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          child!,
                          if (golgeOpak > 0.01)
                            IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: clamped >= 0
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    end: clamped >= 0
                                        ? Alignment.centerLeft
                                        : Alignment.centerRight,
                                    colors: [
                                      Colors.black.withValues(alpha: golgeOpak),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Üst Yüzer Kontrol Şeridi (Dokununca açılır/kapanır)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            top: _kontrollerGorunur ? 0 : -110,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                8,
                MediaQuery.of(context).padding.top + 6,
                8,
                10,
              ),
              decoration: BoxDecoration(
                color: const Color(0xE6082C24),
                border: Border(
                  bottom: BorderSide(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.45),
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context, _mevcutSayfa),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      'Tam Ekran Mushaf • Sayfa $_mevcutSayfa / 604',
                      style: const TextStyle(
                        color: Color(0xFFFFE57F),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_ayracSayfa != null)
                    InkWell(
                      onTap: () => _sayfayaAtla(_ayracSayfa!),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC62828),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.bookmark_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'S.$_ayracSayfa',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: _beyazKagit ? 'Krem / Tema Sayfa' : 'Beyaz Sayfa (Siyah Yazı)',
                    onPressed: _kagitRengiDegistir,
                    icon: Icon(
                      _beyazKagit ? Icons.light_mode_rounded : Icons.auto_stories_rounded,
                      color: _beyazKagit
                          ? const Color(0xFFFFD54F)
                          : Colors.white70,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tecvid Renkleri',
                    onPressed: () =>
                        setState(() => _tecvidRenkli = !_tecvidRenkli),
                    icon: Icon(
                      Icons.palette_outlined,
                      color: _tecvidRenkli
                          ? const Color(0xFFFFD54F)
                          : Colors.white54,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yazıyı Küçült',
                    onPressed: () => setState(
                      () => _yaziBoyutu = (_yaziBoyutu - 2).clamp(18, 40),
                    ),
                    icon: const Icon(Icons.text_decrease, color: Colors.white),
                  ),
                  IconButton(
                    tooltip: 'Yazıyı Büyüt',
                    onPressed: () => setState(
                      () => _yaziBoyutu = (_yaziBoyutu + 2).clamp(18, 40),
                    ),
                    icon: const Icon(Icons.text_increase, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),

          // Alt Yüzer Mini Ses + Sayfa Kaydırma Çubuğu (Dokununca açılır/kapanır)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            bottom: _kontrollerGorunur ? 14 : -130,
            left: 14,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xF0072921),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD54F),
                      foregroundColor: const Color(0xFF072921),
                    ),
                    onPressed: () =>
                        _calanIndex != null ? _durdur() : _indeksiCal(0),
                    icon: Icon(
                      _calanIndex != null ? Icons.stop : Icons.play_arrow,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Sonraki Sayfa (Soldan Devam)',
                    onPressed: _mevcutSayfa < 604
                        ? () => _sayfayaAtla(_mevcutSayfa + 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 9,
                        ),
                        activeTrackColor: const Color(0xFFFFD54F),
                        inactiveTrackColor: Colors.white24,
                        thumbColor: const Color(0xFFFFE57F),
                      ),
                      child: Slider(
                        min: 1,
                        max: 604,
                        value: _mevcutSayfa.toDouble(),
                        onChanged: (v) {
                          final s = v.round();
                          setState(() => _mevcutSayfa = s);
                          _pageCtrl.jumpToPage(s - 1);
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Önceki Sayfa',
                    onPressed: _mevcutSayfa > 1
                        ? () => _sayfayaAtla(_mevcutSayfa - 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, color: Colors.white),
                  ),
                  IconButton(
                    tooltip: 'Tecvid Rehberi',
                    onPressed: () => TecvidParser.renkRehberiGoster(context),
                    icon: const Icon(
                      Icons.help_outline,
                      color: Color(0xFFFFE57F),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
