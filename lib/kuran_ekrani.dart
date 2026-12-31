import 'dart:async';
import 'dart:ui' show FontFeature;
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'paylasim_karti.dart';
import 'sure_isimleri.dart';
import 'kitap_mushaf_widget.dart';
import 'tam_ekran_mushaf_ekrani.dart';
import 'tecvid_parser.dart';
import 'kuran_gelismis_servisi.dart';

const List<(String, String)> mealDilleri = [
  ('tr.diyanet', 'Türkçe (Diyanet)'),
  ('tr.yazir', 'Türkçe (Elmalılı)'),
  ('en.sahih', 'English (Sahih Intl)'),
  ('de.bubenheim', 'Deutsch'),
  ('fr.hamidullah', 'Français'),
];

const List<(String, String)> kariler = [
  ('ar.alafasy', 'Mishary Alafasy'),
  ('ar.husary', 'El-Husarî (Tecvid İçin)'),
  ('ar.husarymujawwad', 'El-Husarî (Mücevved • Yavaş)'),
  ('ar.minshawi', 'Muhammed Sıddık el-Minşâvî'),
  ('ar.abdulbasitmurattal', 'Abdülbâsıt Abdüssamed'),
  ('ar.mahermuaiqly', 'Mâhir el-Muaykilî'),
  ('ar.abdurrahmaansudais', 'Abdurrahman es-Sudeys'),
  ('ar.shaatree', 'Ebû Bekir eş-Şâtırî'),
  ('tr.vakfi-audio', 'Diyanet Vakfı (Türkçe Sesli Meal)'),
];

const List<double> oynatmaHizlari = [0.75, 1.0, 1.25, 1.5, 2.0];
const List<int> tekrarSecenekleri = [1, 3, 5];

enum OkumaModu {
  sadeceArapca('Kitap Modu (Arapça)'),
  arapcaOkunus('Arapça + Okunuş'),
  arapcaMeal('Arapça + Meal'),
  sadeceMeal('Sadece Türkçe Meal'),
  hepsi('Hepsi');

  final String etiket;
  const OkumaModu(this.etiket);
}

String _trNorm(String s) {
  return s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u')
      .replaceAll('\'', '');
}

String _kariAdi(String kod) {
  return kariler
      .firstWhere((e) => e.$1 == kod, orElse: () => kariler.first)
      .$2;
}

// ---------------- PREMIUM ANİMASYONLU & KAYDIRILABİLİR SES OYNATICI DOCK ----------------


/// Liste / Meal modunda çalan ayet için kelime kelime altın vurgulayıcı ve
/// sağdan sola akan canlı okuma çubuğu.
class _CanliAyetOkumaWidget extends StatefulWidget {
  final AudioPlayer player;
  final String metin;
  final double yaziBoyutu;
  final bool koyuMod;
  final Color metinRengi;
  final bool tecvidRenkli;

  const _CanliAyetOkumaWidget({
    required this.player,
    required this.metin,
    required this.yaziBoyutu,
    required this.koyuMod,
    required this.metinRengi,
    this.tecvidRenkli = true,
  });

  @override
  State<_CanliAyetOkumaWidget> createState() => _CanliAyetOkumaWidgetState();
}

class _CanliAyetOkumaWidgetState extends State<_CanliAyetOkumaWidget> {
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  Duration _poz = Duration.zero;
  Duration _sur = Duration.zero;

  Future<void> _sureVePozisyonCek() async {
    try {
      final d = await widget.player.getDuration();
      final p = await widget.player.getCurrentPosition();
      if (!mounted) return;
      if ((d != null && d.inMilliseconds > 0) || (p != null && p.inMilliseconds > 0)) {
        setState(() {
          if (d != null && d.inMilliseconds > 0) _sur = d;
          if (p != null) _poz = p;
        });
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _sureVePozisyonCek();
    _posSub = widget.player.onPositionChanged.listen((d) {
      if (!mounted) return;
      if (_sur.inMilliseconds <= 0) {
        _sureVePozisyonCek();
      }
      setState(() => _poz = d);
    });
    _durSub = widget.player.onDurationChanged.listen((d) {
      if (mounted && d.inMilliseconds > 0) setState(() => _sur = d);
    });
  }

  @override
  void didUpdateWidget(covariant _CanliAyetOkumaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.metin != widget.metin) {
      _poz = Duration.zero;
      _sur = Duration.zero;
      _sureVePozisyonCek();
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kelimeSayisi = widget.metin.trim().split(RegExp(r'\s+')).length;
    final tahminiMs = (kelimeSayisi * 750).clamp(2500, 45000);
    final etkiliSureMs = _sur.inMilliseconds > 0 ? _sur.inMilliseconds : tahminiMs;
    // Ses akışı ile görsel ilerleme gölgesi arasındaki ~240ms gecikmeyi telafi et
    final telafiPozMs = _poz.inMilliseconds > 0 ? (_poz.inMilliseconds + 240) : 0;
    final ilerleme = telafiPozMs > 0
        ? (telafiPozMs / etkiliSureMs).clamp(0.0, 1.0)
        : 0.0;
    final spanlar = TecvidParser.parseKelimeTakip(
      metin: widget.metin,
      ilerleme: ilerleme,
      koyuMod: widget.koyuMod,
      tecvidAktif: widget.tecvidRenkli,
    );
    final rootSpan = TextSpan(
      style: TextStyle(
        fontFamily: 'MushafNaskh',
        fontSize: widget.yaziBoyutu,
        height: 2.15,
        color: widget.metinRengi,
      ),
      children: spanlar,
    );
    final uzunluk = rootSpan.toPlainText().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OkTakipliMetin(
          textSpan: rootSpan,
          textAlign: TextAlign.right,
          okAktif: uzunluk > 0,
          aktifBaslangic: 0,
          aktifUzunluk: uzunluk,
          ilerleme: ilerleme,
          koyuMod: widget.koyuMod,
        ),
      ],
    );
  }
}

class _SesOynaticiDock extends StatefulWidget {
  final AudioPlayer player;
  final bool caliyor;
  final String baslik;
  final String kariKodu;
  final double hiz;
  final int tekrar;
  final double ilerleme;
  final VoidCallback onOnceki;
  final VoidCallback onOynatDurdur;
  final VoidCallback onSonraki;
  final VoidCallback onHizDegistir;
  final VoidCallback onTekrarDegistir;
  final void Function(String kod) onKariSec;

  const _SesOynaticiDock({
    required this.player,
    required this.caliyor,
    required this.baslik,
    required this.kariKodu,
    required this.hiz,
    required this.tekrar,
    required this.ilerleme,
    required this.onOnceki,
    required this.onOynatDurdur,
    required this.onSonraki,
    required this.onHizDegistir,
    required this.onTekrarDegistir,
    required this.onKariSec,
  });

  @override
  State<_SesOynaticiDock> createState() => _SesOynaticiDockState();
}

class _SesOynaticiDockState extends State<_SesOynaticiDock>
    with SingleTickerProviderStateMixin {
  Duration _pozisyon = Duration.zero;
  Duration _sure = Duration.zero;
  bool _duraklatildi = false;
  bool _surukleniyor = false;
  bool _genisletildi = false;
  double _suruklemeMs = 0;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  late final AnimationController _eqCtrl;

  @override
  void initState() {
    super.initState();
    _eqCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    _posSub = widget.player.onPositionChanged.listen((d) {
      if (!mounted || _surukleniyor) return;
      setState(() => _pozisyon = d);
    });
    _durSub = widget.player.onDurationChanged.listen((d) {
      if (!mounted) return;
      setState(() => _sure = d);
    });
    _stateSub = widget.player.onPlayerStateChanged.listen((st) {
      if (!mounted) return;
      final paused = st == PlayerState.paused;
      final playing = st == PlayerState.playing;
      setState(() => _duraklatildi = paused);
      if (playing) {
        if (!_eqCtrl.isAnimating) _eqCtrl.repeat(reverse: true);
      } else {
        _eqCtrl.stop();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _SesOynaticiDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.caliyor && oldWidget.caliyor) {
      _eqCtrl.stop();
      setState(() {
        _pozisyon = Duration.zero;
        _sure = Duration.zero;
        _duraklatildi = false;
      });
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _eqCtrl.dispose();
    super.dispose();
  }

  String _sureMetni(Duration d) {
    final dk = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final sn = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$dk:$sn';
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _sure.inMilliseconds > 0 ? _sure.inMilliseconds.toDouble() : 1.0;
    final curMs = _surukleniyor
        ? _suruklemeMs.clamp(0.0, maxMs)
        : _pozisyon.inMilliseconds.toDouble().clamp(0.0, maxMs);
    final aktifOynuyor = widget.caliyor && !_duraklatildi;

    if (!_genisletildi) {
      final oran = maxMs > 0 ? (curMs / maxMs).clamp(0.0, 1.0) : 0.0;
      return Container(
        margin: const EdgeInsets.fromLTRB(10, 2, 10, 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0C5646), Color(0xFF05271F)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              child: LinearProgressIndicator(
                value: widget.caliyor ? oran : widget.ilerleme.clamp(0.0, 1.0),
                minHeight: 2.5,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD54F)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      if (!widget.caliyor) {
                        widget.onOynatDurdur();
                      } else if (_duraklatildi) {
                        await widget.player.resume();
                      } else {
                        await widget.player.pause();
                      }
                    },
                    icon: Icon(
                      aktifOynuyor
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_filled_rounded,
                      color: const Color(0xFFF6D97A),
                      size: 30,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.baslik,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onOnceki,
                    icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 22),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onSonraki,
                    icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 22),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Oynatıcıyı Genişlet',
                    onPressed: () => setState(() => _genisletildi = true),
                    icon: const Icon(Icons.expand_less_rounded, color: Color(0xFFF6D97A), size: 22),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E604E), Color(0xFF052921)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFF0C75E).withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Üst Satır: Animasyonlu Ekolayzer + Başlık + Kâri Seçici
            Row(
              children: [
                if (aktifOynuyor)
                  AnimatedBuilder(
                    animation: _eqCtrl,
                    builder: (_, _) {
                      final t = _eqCtrl.value;
                      return SizedBox(
                        width: 20,
                        height: 16,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _EqBar(height: 5 + 10 * t),
                            _EqBar(height: 14 - 8 * t),
                            _EqBar(height: 7 + 9 * (1 - t)),
                            _EqBar(height: 4 + 11 * t),
                          ],
                        ),
                      );
                    },
                  )
                else
                  const Icon(
                    Icons.headphones_rounded,
                    size: 18,
                    color: Color(0xFFF6D97A),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.baslik,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (ctx) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF0C342A), Color(0xFF061E18)],
                          ),
                          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                          border: Border(
                            top: BorderSide(color: Color(0xFFE5C158), width: 1.2),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Row(
                                  children: [
                                    Icon(Icons.record_voice_over_rounded, color: Color(0xFFF6D97A), size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Kâri (Hoca) Seçimi',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ...kariler.map((k) {
                                  final secili = k.$1 == widget.kariKodu;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        widget.onKariSec(k.$1);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                        decoration: BoxDecoration(
                                          color: secili
                                              ? const Color(0xFFE5C158).withValues(alpha: 0.18)
                                              : Colors.white.withValues(alpha: 0.06),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: secili
                                                ? const Color(0xFFF6D97A)
                                                : Colors.white.withValues(alpha: 0.12),
                                            width: secili ? 1.2 : 0.8,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 15,
                                              backgroundColor: secili
                                                  ? const Color(0xFFF6D97A)
                                                  : Colors.white.withValues(alpha: 0.12),
                                              child: Icon(
                                                Icons.headphones_rounded,
                                                size: 16,
                                                color: secili ? const Color(0xFF062820) : const Color(0xFFF6D97A),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                k.$2,
                                                style: TextStyle(
                                                  color: secili ? const Color(0xFFF6D97A) : Colors.white,
                                                  fontSize: 13.5,
                                                  fontWeight: secili ? FontWeight.w800 : FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (secili)
                                              const Icon(Icons.check_circle_rounded, color: Color(0xFFF6D97A), size: 20),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.record_voice_over_rounded, size: 13, color: Color(0xFFF6D97A)),
                        const SizedBox(width: 5),
                        Text(
                          _kariAdi(widget.kariKodu).split(' ').first,
                          style: const TextStyle(
                            color: Color(0xFFF6D97A),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 16,
                          color: Color(0xFFF6D97A),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: 'Küçült',
                  onPressed: () => setState(() => _genisletildi = false),
                  icon: const Icon(Icons.expand_more_rounded, color: Color(0xFFF6D97A), size: 22),
                ),
              ],
            ),

            // Kaydırılabilir (Seekable) Altın Ses İlerleme Çubuğu
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  widget.caliyor
                      ? _sureMetni(Duration(milliseconds: curMs.round()))
                      : '00:00',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4.0,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7.0,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 14,
                      ),
                      activeTrackColor: const Color(0xFFFFD54F),
                      inactiveTrackColor: Colors.white30,
                      thumbColor: const Color(0xFFFFE57F),
                      overlayColor:
                          const Color(0xFFFFD54F).withValues(alpha: 0.30),
                    ),
                    child: Slider(
                      min: 0,
                      max: widget.caliyor ? maxMs : 1.0,
                      value: widget.caliyor
                          ? curMs
                          : widget.ilerleme.clamp(0.0, 1.0),
                      onChangeStart: widget.caliyor
                          ? (v) => setState(() {
                                _surukleniyor = true;
                                _suruklemeMs = v;
                              })
                          : null,
                      onChanged: widget.caliyor
                          ? (v) => setState(() => _suruklemeMs = v)
                          : null,
                      onChangeEnd: widget.caliyor
                          ? (v) async {
                              await widget.player
                                  .seek(Duration(milliseconds: v.round()));
                              if (mounted) {
                                setState(() {
                                  _pozisyon = Duration(milliseconds: v.round());
                                  _surukleniyor = false;
                                });
                              }
                            }
                          : null,
                    ),
                  ),
                ),
                Text(
                  widget.caliyor && _sure.inMilliseconds > 0
                      ? _sureMetni(_sure)
                      : '--:--',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),

            // Alt Kontrol Satırı: Hız + Önceki / Oynat-Duraklat / Durdur / Sonraki + Tekrar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: widget.onHizDegistir,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${widget.hiz}x',
                      style: const TextStyle(
                        color: Color(0xFFF6D97A),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.onOnceki,
                      icon: const Icon(
                        Icons.skip_previous_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF6D97A).withValues(alpha: aktifOynuyor ? 0.42 : 0.22),
                            blurRadius: aktifOynuyor ? 14 : 6,
                          ),
                        ],
                      ),
                      child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF6D97A),
                        foregroundColor: const Color(0xFF062E25),
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(11),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        if (!widget.caliyor) {
                          widget.onOynatDurdur();
                        } else if (_duraklatildi) {
                          await widget.player.resume();
                        } else {
                          await widget.player.pause();
                        }
                      },
                      child: Icon(
                        aktifOynuyor
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 24,
                      ),
                    ),
                    ),
                    if (widget.caliyor) ...[
                      const SizedBox(width: 2),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Durdur',
                        onPressed: widget.onOynatDurdur,
                        icon: const Icon(
                          Icons.stop_circle_outlined,
                          color: Colors.white70,
                          size: 23,
                        ),
                      ),
                    ],
                    const SizedBox(width: 2),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.onSonraki,
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: widget.onTekrarDegistir,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: widget.tekrar > 1
                          ? const Color(0xFFF0C75E).withValues(alpha: 0.28)
                          : Colors.white12,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.repeat_rounded,
                          size: 13,
                          color: Color(0xFFF6D97A),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${widget.tekrar}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EqBar extends StatelessWidget {
  final double height;
  const _EqBar({required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3.2,
      height: height.clamp(3.0, 16.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF6D97A),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class SureOzet {
  final int numara;
  final String arapcaAd;
  final String turkceAd;
  final int ayetSayisi;

  SureOzet({
    required this.numara,
    required this.arapcaAd,
    required this.turkceAd,
    required this.ayetSayisi,
  });
}

class KuranEkrani extends StatefulWidget {
  const KuranEkrani({super.key});

  @override
  State<KuranEkrani> createState() => _KuranEkraniState();
}

class _KuranEkraniState extends State<KuranEkrani> {
  static const _oneCikanlar = [
    (36, 'Yâsîn'),
    (67, 'Mülk'),
    (48, 'Fetih'),
    (55, 'Rahmân'),
    (56, 'Vâkıa'),
    (18, 'Kehf'),
  ];

  List<SureOzet> _sureler = [];
  bool _yukleniyor = true;
  String? _hata;
  String _arama = '';
  final Set<int> _tamamlananCuzler = {};
  int? _sonSureNo;
  String? _sonSureAd;
  int _hatimHedefGun = 30;

  @override
  void initState() {
    super.initState();
    _sureleriYukle();
    _kayitlariYukle();
  }

  Future<void> _kayitlariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final liste = prefs.getStringList('hatim_cuzler') ?? [];
    if (!mounted) return;
    setState(() {
      _tamamlananCuzler
        ..clear()
        ..addAll(liste.map(int.parse));
      _sonSureNo = prefs.getInt('son_sure_no');
      _sonSureAd = _sonSureNo != null
          ? sureTurkceAdi(_sonSureNo!, prefs.getString('son_sure_ad') ?? '')
          : prefs.getString('son_sure_ad');
      _hatimHedefGun = prefs.getInt('hatim_hedef_gun') ?? 30;
    });
  }

  Future<void> _cuzDegistir(int cuzNo) async {
    setState(() {
      if (_tamamlananCuzler.contains(cuzNo)) {
        _tamamlananCuzler.remove(cuzNo);
      } else {
        _tamamlananCuzler.add(cuzNo);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'hatim_cuzler',
      _tamamlananCuzler.map((e) => e.toString()).toList(),
    );
  }

  Future<void> _sureleriYukle() async {
    if (!mounted) return;
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final res = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final data = json['data'] as List<dynamic>;
        if (!mounted) return;
        setState(() {
          _sureler = data.map((e) {
            final no = e['number'] as int;
            return SureOzet(
              numara: no,
              arapcaAd: e['name'] as String,
              turkceAd: sureTurkceAdi(no, e['englishName'] as String),
              ayetSayisi: e['numberOfAyahs'] as int,
            );
          }).toList();
          _yukleniyor = false;
        });
      } else {
        setState(() {
          _hata = 'Sure listesi alınamadı (${res.statusCode}).';
          _yukleniyor = false;
        });
      }
    } catch (_) {
      setState(() {
        _hata = 'İnternet bağlantısı gerekli. Bağlanıp tekrar deneyin.';
        _yukleniyor = false;
      });
    }
  }

  Future<void> _sureAc(SureOzet s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('son_sure_no', s.numara);
    await prefs.setString('son_sure_ad', s.turkceAd);
    if (!mounted) return;
    setState(() {
      _sonSureNo = s.numara;
      _sonSureAd = s.turkceAd;
    });
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SureDetayEkrani(sure: s)),
    );
  }

  void _numaraIleAc(int no, String ad) {
    final eslesen = _sureler.where((e) => e.numara == no);
    if (eslesen.isNotEmpty) {
      _sureAc(eslesen.first);
    } else {
      _sureAc(
        SureOzet(
          numara: no,
          arapcaAd: '',
          turkceAd: sureTurkceAdi(no, ad),
          ayetSayisi: 0,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = _trNorm(_arama.trim());
    final filtreli = _sureler
        .where(
          (s) =>
              q.isEmpty ||
              _trNorm(s.turkceAd).contains(q) ||
              s.numara.toString() == _arama.trim(),
        )
        .toList();
    final hatimOran = _tamamlananCuzler.length / 30.0;
    final kalanSayfa = (30 - _tamamlananCuzler.length) * 20;
    final gunlukSayfa =
        _hatimHedefGun > 0 ? (kalanSayfa / _hatimHedefGun).ceil() : 20;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_rounded, size: 19, color: Color(0xFFE5C158)),
              SizedBox(width: 8),
              Text(
                "Kur'an & Tecvidli Mushaf",
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ],
          ),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list_alt), text: 'Sureler'),
              Tab(icon: Icon(Icons.auto_stories), text: 'Mushaf (604)'),
              Tab(icon: Icon(Icons.headphones), text: 'Hatim'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: SURELER
            Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: _oneCikanlar.map((item) {
                      final (no, ad) = item;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.play_arrow, size: 18),
                          label: Text(ad),
                          onPressed: () => _numaraIleAc(no, ad),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (_sonSureNo != null && _sonSureAd != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _numaraIleAc(_sonSureNo!, _sonSureAd!),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bookmark, color: Color(0xFFFFD54F)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Kaldığınız Yer: $_sonSureNo. $_sonSureAd Suresi',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.white70,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Sure adı veya numarası ara (örn. Bakara, 36)...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _arama = v),
                  ),
                ),
                Expanded(
                  child: _yukleniyor
                      ? const Center(child: CircularProgressIndicator())
                      : _hata != null
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_hata!, textAlign: TextAlign.center),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: _sureleriYukle,
                                    child: const Text('Tekrar Dene'),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtreli.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final s = filtreli[i];
                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: Theme.of(context).brightness == Brightness.dark
                                          ? const [Color(0xFF10241F), Color(0xFF0C1B17)]
                                          : const [Color(0xFFFFFFFF), Color(0xFFF6F2E7)],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFE5C158).withValues(alpha: 0.30),
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 4,
                                    ),
                                    leading: Container(
                                      width: 40,
                                      height: 40,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFF0B5D4B), Color(0xFF0F7660)],
                                        ),
                                        border: Border.all(
                                          color: const Color(0xFFE5C158),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Text(
                                        '${s.numara}',
                                        style: const TextStyle(
                                          color: Color(0xFFFDE68A),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      '${s.turkceAd} Suresi',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${s.ayetSayisi} ayet • Tecvidli & Sesli',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          s.arapcaAd,
                                          style: const TextStyle(
                                            fontSize: 17.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFE5C158),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0B5D4B).withValues(alpha: 0.25),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 16,
                                            color: Color(0xFFE5C158),
                                          ),
                                        ),
                                      ],
                                    ),
                                    onTap: () => _sureAc(s),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),

            // TAB 2: TECVİDLİ TAM SAYFA MUSHAF (1-604)
            const _MushafSayfaSekmesi(),

            // TAB 3: HATİM & SESLİ CÜZLER
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0B5D4B), Color(0xFF083D32)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${_tamamlananCuzler.length} / 30 Cüz Tamamlandı',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$_hatimHedefGun gün hedefi • Günde ~$gunlukSayfa sayfa',
                          style: const TextStyle(
                            color: Color(0xFFE8D5A3),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: hatimOran,
                            minHeight: 10,
                            backgroundColor: Colors.white24,
                            color: const Color(0xFFFFD54F),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Builder(
                          builder: (ctx) {
                            int siradakiCuz = 1;
                            for (int c = 1; c <= 30; c++) {
                              if (!_tamamlananCuzler.contains(c)) {
                                siradakiCuz = c;
                                break;
                              }
                            }
                            return SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CuzDetayEkrani(cuzNo: siradakiCuz),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE5C158),
                                  foregroundColor: const Color(0xFF07231C),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.headphones_rounded, size: 19),
                                label: Text(
                                  '$siradakiCuz. Cüzü Sesli Dinle & Takip Et',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [15, 30, 60, 90].map((gun) {
                      return ChoiceChip(
                        label: Text('$gun Gün'),
                        selected: _hatimHedefGun == gun,
                        onSelected: (_) async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setInt('hatim_hedef_gun', gun);
                          if (!mounted) return;
                          setState(() => _hatimHedefGun = gun);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.2,
                      ),
                      itemCount: 30,
                      itemBuilder: (context, i) {
                        final cuzNo = i + 1;
                        final bitti = _tamamlananCuzler.contains(cuzNo);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: bitti
                                ? cs.primaryContainer
                                : cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: bitti ? cs.primary : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => _cuzDegistir(cuzNo),
                                child: Icon(
                                  bitti
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: bitti ? cs.primary : cs.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _cuzDegistir(cuzNo),
                                  child: Text(
                                    '$cuzNo. Cüz',
                                    style: TextStyle(
                                      fontWeight: bitti
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CuzDetayEkrani(cuzNo: cuzNo),
                                    ),
                                  );
                                },
                                icon: Icon(
                                  Icons.play_circle_fill,
                                  color: cs.primary,
                                ),
                                tooltip: '$cuzNo. Cüzü sesli dinle',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- TAM SAYFA TECVİDLİ MUSHAF (1 - 604) ----------------

class _MushafAyet {
  final int globalNo;
  final int sureNo;
  final int ayetNo;
  final String tecvidliArapca;
  final String okunus;
  final String meal;
  final int cuzNo;

  _MushafAyet({
    required this.globalNo,
    required this.sureNo,
    required this.ayetNo,
    required this.tecvidliArapca,
    required this.okunus,
    required this.meal,
    required this.cuzNo,
  });
}

class _MushafSayfaSekmesi extends StatefulWidget {
  const _MushafSayfaSekmesi();

  @override
  State<_MushafSayfaSekmesi> createState() => _MushafSayfaSekmesiState();
}

class _MushafSayfaSekmesiState extends State<_MushafSayfaSekmesi> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  int _sayfa = 1;
  bool _tecvidRenkli = true;
  OkumaModu _mod = OkumaModu.sadeceArapca;
  String _mealKodu = 'tr.diyanet';
  String _kariKodu = 'ar.alafasy';
  double _yaziBoyutu = 24;
  double _hiz = 1.0;
  int _tekrar = 1;
  int _mevcutTekrarSayac = 0;
  bool _yukleniyor = true;
  String? _hata;
  List<_MushafAyet> _ayetler = [];
  int? _calanIndex;
  final Set<int> _yerImleri = {};

  @override
  void initState() {
    super.initState();
    _tercihleriYukle();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (!mounted || _calanIndex == null) return;
      _mevcutTekrarSayac++;
      if (_mevcutTekrarSayac < _tekrar) {
        _indeksiCal(_calanIndex!, sayaciSifirla: false);
        return;
      }
      final sonraki = _calanIndex! + 1;
      if (sonraki < _ayetler.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  @override
  void dispose() {
    _bitisSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _tercihleriYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final imler = prefs.getStringList('mushaf_yer_imleri') ?? [];
    if (!mounted) return;
    setState(() {
      _sayfa = (prefs.getInt('mushaf_son_sayfa') ?? 1).clamp(1, 604);
      _mealKodu = prefs.getString('kuran_meal_kodu') ?? 'tr.diyanet';
      _kariKodu = prefs.getString('kuran_kari_kodu') ?? 'ar.alafasy';
      _hiz = prefs.getDouble('kuran_ses_hizi') ?? 1.0;
      _tecvidRenkli = prefs.getBool('kuran_tecvid') ?? true;
      _yerImleri
        ..clear()
        ..addAll(imler.map(int.parse));
    });
    await _sayfayiYukle();
  }

  Future<void> _yerImiDegistir() async {
    if (!mounted) return;
    setState(() {
      if (_yerImleri.contains(_sayfa)) {
        _yerImleri.remove(_sayfa);
      } else {
        _yerImleri.add(_sayfa);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'mushaf_yer_imleri',
      _yerImleri.map((e) => e.toString()).toList(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 1),
          content: Text(
            _yerImleri.contains(_sayfa)
                ? 'Sayfa $_sayfa ayraçlara eklendi.'
                : 'Sayfa $_sayfa ayraçlardan çıkarıldı.',
          ),
        ),
      );
    }
  }

  void _yerImleriniGoster() {
    final sirali = _yerImleri.toList()..sort();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kayıtlı Sayfa Ayraçlarım',
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (sirali.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text('Henüz ayraç eklemediniz. Üstteki ayraç simgesine dokunun.'),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: sirali.map((s) {
                  return ActionChip(
                    avatar: const Icon(Icons.bookmark, size: 16),
                    label: Text('Sayfa $s'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _sayfayaGit(s);
                    },
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _sayfayaGit(int yeniSayfa) async {
    final hedef = yeniSayfa.clamp(1, 604);
    await _durdur();
    if (!mounted) return;
    setState(() => _sayfa = hedef);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('mushaf_son_sayfa', hedef);
    await _sayfayiYukle();
  }

  Future<void> _sayfayiYukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final sonuclar = await Future.wait([
        http
            .get(Uri.parse('https://api.alquran.cloud/v1/page/$_sayfa/quran-tajweed'))
            .timeout(const Duration(seconds: 14)),
        http
            .get(Uri.parse('https://api.alquran.cloud/v1/page/$_sayfa/en.transliteration'))
            .timeout(const Duration(seconds: 14)),
        http
            .get(Uri.parse('https://api.alquran.cloud/v1/page/$_sayfa/$_mealKodu'))
            .timeout(const Duration(seconds: 14)),
      ]);
      if (sonuclar[0].statusCode == 200 && sonuclar[2].statusCode == 200) {
        final arAyahs =
            (jsonDecode(sonuclar[0].body)['data']['ayahs'] as List<dynamic>);
        final okAyahs = sonuclar[1].statusCode == 200
            ? (jsonDecode(sonuclar[1].body)['data']['ayahs'] as List<dynamic>)
            : <dynamic>[];
        final trAyahs =
            (jsonDecode(sonuclar[2].body)['data']['ayahs'] as List<dynamic>);
        final liste = <_MushafAyet>[];
        for (int i = 0; i < arAyahs.length; i++) {
          final a = arAyahs[i] as Map<String, dynamic>;
          liste.add(
            _MushafAyet(
              globalNo: a['number'] as int,
              sureNo: a['surah']['number'] as int,
              ayetNo: a['numberInSurah'] as int,
              tecvidliArapca: a['text'] as String,
              okunus: i < okAyahs.length ? (okAyahs[i]['text'] as String? ?? '') : '',
              meal: i < trAyahs.length ? (trAyahs[i]['text'] as String? ?? '') : '',
              cuzNo: (a['juz'] as int?) ?? 1,
            ),
          );
        }
        if (mounted) {
          setState(() {
            _ayetler = liste;
            _yukleniyor = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hata = 'Sayfa yüklenemedi.';
            _yukleniyor = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hata = 'İnternet bağlantınızı kontrol edin.';
          _yukleniyor = false;
        });
      }
    }
  }

  Future<void> _indeksiCal(int index, {bool sayaciSifirla = true}) async {
    if (index < 0 || index >= _ayetler.length) return;
    if (sayaciSifirla) _mevcutTekrarSayac = 0;
    final globalNo = _ayetler[index].globalNo;
    try {
      setState(() => _calanIndex = index);
      await kariSesOynat(_player, _kariKodu, globalNo, sonrakiGlobalNo: (index + 1 < _ayetler.length) ? _ayetler[index + 1].globalNo : null);
      await _player.setPlaybackRate(_hiz);
    } catch (_) {
      if (mounted) {
        setState(() => _calanIndex = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ses oynatılamadı, interneti kontrol edin.')),
        );
      }
    }
  }

  Future<void> _durdur() async {
    await _player.stop();
    if (mounted) setState(() => _calanIndex = null);
  }

  Future<void> _hizDegistir() async {
    final idx = oynatmaHizlari.indexOf(_hiz);
    final yeni = oynatmaHizlari[(idx + 1) % oynatmaHizlari.length];
    setState(() => _hiz = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('kuran_ses_hizi', yeni);
    if (_calanIndex != null) await _player.setPlaybackRate(yeni);
  }

  void _tekrarDegistir() {
    final idx = tekrarSecenekleri.indexOf(_tekrar);
    if (!mounted) return;
    setState(() => _tekrar = tekrarSecenekleri[(idx + 1) % tekrarSecenekleri.length]);
  }

  Future<void> _kariDegistir(String kod) async {
    setState(() => _kariKodu = kod);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kuran_kari_kodu', kod);
    if (_calanIndex != null) {
      await _indeksiCal(_calanIndex!);
    }
  }

  void _mushafAyarlarMenusuAc(int cuzNo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final cs = Theme.of(ctx).colorScheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.menu_book_rounded, color: Color(0xFFE5C158)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Mushaf Okuma Ayarları',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _yerImleriniGoster();
                        },
                        icon: const Icon(Icons.bookmarks_outlined, size: 18),
                        label: const Text('Ayraçlar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Hızlı Sayfa Atlama
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Sayfa: $_sayfa / 604', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${((_sayfa - 1) ~/ 20) + 1}. Cüz', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      activeTrackColor: const Color(0xFFE5C158),
                      thumbColor: const Color(0xFFE5C158),
                    ),
                    child: Slider(
                      min: 1,
                      max: 604,
                      value: _sayfa.toDouble(),
                      onChanged: (v) {
                        setState(() => _sayfa = v.round());
                        setSheet(() {});
                      },
                      onChangeEnd: (v) => _sayfayaGit(v.round()),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Görünüm Modu
                  const Text('Görünüm Modu', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: OkumaModu.values.map((m) {
                      final secili = _mod == m;
                      return ChoiceChip(
                        label: Text(m.etiket),
                        selected: secili,
                        onSelected: (_) {
                          setState(() => _mod = m);
                          setSheet(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  // Tecvid Renklendirme
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Tecvid Renklendirme', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          value: _tecvidRenkli,
                          onChanged: (v) async {
                            setState(() => _tecvidRenkli = v);
                            setSheet(() {});
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('kuran_tecvid', v);
                          },
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tecvid renk anlamları',
                        onPressed: () {
                          Navigator.pop(ctx);
                          TecvidParser.renkRehberiGoster(context);
                        },
                        icon: const Icon(Icons.help_outline_rounded, color: Color(0xFFE5C158)),
                      ),
                    ],
                  ),
                  // Yazı Boyutu
                  Row(
                    children: [
                      const Text('Arapça Yazı Boyutu', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      const Spacer(),
                      IconButton.outlined(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() => _yaziBoyutu = (_yaziBoyutu - 2).clamp(18, 36));
                          setSheet(() {});
                        },
                        icon: const Icon(Icons.text_decrease, size: 18),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text('${_yaziBoyutu.round()}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      IconButton.outlined(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() => _yaziBoyutu = (_yaziBoyutu + 2).clamp(18, 36));
                          setSheet(() {});
                        },
                        icon: const Icon(Icons.text_increase, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Meal Dili
                  Row(
                    children: [
                      const Text('Meal Dili', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      const Spacer(),
                      DropdownButton<String>(
                        value: _mealKodu,
                        underline: const SizedBox.shrink(),
                        items: mealDilleri
                            .map((d) => DropdownMenuItem(value: d.$1, child: Text(d.$2)))
                            .toList(),
                        onChanged: (kod) async {
                          if (kod == null) return;
                          setState(() => _mealKodu = kod);
                          setSheet(() {});
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setString('kuran_meal_kodu', kod);
                          await _sayfayiYukle();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final ilkSureAdi =
        _ayetler.isNotEmpty ? sureTurkceAdi(_ayetler.first.sureNo) : '';
    final cuzNo = _ayetler.isNotEmpty ? _ayetler.first.cuzNo : 1;
    final ayracta = _yerImleri.contains(_sayfa);

    final dockBaslik = _calanIndex != null && _calanIndex! < _ayetler.length
        ? '${sureTurkceAdi(_ayetler[_calanIndex!].sureNo)} • ${_ayetler[_calanIndex!].ayetNo}. Ayet'
        : 'Sayfa $_sayfa ${ilkSureAdi.isNotEmpty ? "• $ilkSureAdi" : ""}';

    final sesIlerleme = (_calanIndex != null && _ayetler.isNotEmpty)
        ? (_calanIndex! + 1) / _ayetler.length
        : _sayfa / 604.0;

    return Column(
      children: [
        // Tek satırlık sade ve zarif Mushaf kontrol çubuğu (+125px daha geniş okuma alanı)
        Container(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE5C158).withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _sayfa > 1 ? () => _sayfayaGit(_sayfa - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
                tooltip: 'Önceki sayfa',
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _mushafAyarlarMenusuAc(cuzNo),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Sayfa $_sayfa${ilkSureAdi.isNotEmpty ? " • $ilkSureAdi" : ""}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: Color(0xFFE5C158),
                            ),
                          ],
                        ),
                        Text(
                          '$cuzNo. Cüz • %${((_sayfa / 604) * 100).toStringAsFixed(0)} • ${_mod == OkumaModu.sadeceArapca ? "Kitap" : _mod.etiket}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontSize: 11,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _sayfa < 604 ? () => _sayfayaGit(_sayfa + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
                tooltip: 'Sonraki sayfa',
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  await _durdur();
                  if (!context.mounted) return;
                  final donenSayfa = await Navigator.push<int>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TamEkranMushafEkrani(
                        baslangicSayfa: _sayfa,
                        yaziBoyutu: _yaziBoyutu,
                        tecvidRenkli: _tecvidRenkli,
                        kariKodu: _kariKodu,
                      ),
                    ),
                  );
                  if (donenSayfa != null && donenSayfa != _sayfa && mounted) {
                    _sayfayaGit(donenSayfa);
                  }
                },
                icon: const Icon(
                  Icons.fullscreen_rounded,
                  size: 21,
                  color: Color(0xFFE5C158),
                ),
                tooltip: 'Tam Ekran Kitap',
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: _yerImiDegistir,
                icon: Icon(
                  ayracta ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  size: 20,
                  color: ayracta ? const Color(0xFFE5C158) : null,
                ),
                tooltip: 'Ayraçla',
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _mushafAyarlarMenusuAc(cuzNo),
                icon: const Icon(Icons.tune_rounded, size: 20),
                tooltip: 'Mushaf Ayarları',
              ),
            ],
          ),
        ),

        // İçerik
        Expanded(
          child: _yukleniyor
              ? const Center(child: CircularProgressIndicator())
              : _hata != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_hata!),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _sayfayiYukle,
                            child: const Text('Tekrar Dene'),
                          ),
                        ],
                      ),
                    )
                  : _mod == OkumaModu.sadeceArapca
                      ? AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0.06, 0),
                              end: Offset.zero,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slide,
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey<int>(_sayfa),
                            child: KitapMushafSayfasi(
                          ayetler: _ayetler
                              .map(
                                (a) => KitapAyetVerisi(
                                  sureNo: a.sureNo,
                                  sureAdi: sureTurkceAdi(a.sureNo),
                                  ayetNo: a.ayetNo,
                                  tecvidliArapca: a.tecvidliArapca,
                                ),
                              )
                              .toList(),
                          ustSolBaslik: '$cuzNo. Cüz',
                          ustSagBaslik: ilkSureAdi.isNotEmpty
                              ? '$ilkSureAdi Suresi'
                              : "Kur'an-ı Kerim",
                          altSayfaEtiketi: 'Sayfa $_sayfa / 604',
                          yaziBoyutu: _yaziBoyutu,
                          tecvidRenkli: _tecvidRenkli,
                          beyazKagit: true,
                          ayracAktif: ayracta,
                          onAyracDokun: _yerImiDegistir,
                          calanIndex: _calanIndex,
                          player: _player,
                          onAyetDokun: _indeksiCal,
                          onOncekiSayfa:
                              _sayfa > 1 ? () => _sayfayaGit(_sayfa - 1) : null,
                          onSonrakiSayfa: _sayfa < 604
                              ? () => _sayfayaGit(_sayfa + 1)
                              : null,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                          itemCount: _ayetler.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final a = _ayetler[i];
                            final caliyor = _calanIndex == i;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: caliyor
                                    ? cs.primaryContainer
                                    : cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                        color: caliyor
                                            ? const Color(0xFFC59B27)
                                            : Colors.transparent,
                                        width: 1.8,
                                      ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${sureTurkceAdi(a.sureNo)} • ${a.ayetNo}. Ayet',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: cs.primary,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => paylasimKartiGoster(
                                          context: context,
                                          kategori: '${sureTurkceAdi(a.sureNo)} Suresi',
                                          arapca: TecvidParser.temizle(a.tecvidliArapca),
                                          metin: a.meal,
                                          kaynak:
                                              '${sureTurkceAdi(a.sureNo)}, ${a.ayetNo}',
                                        ),
                                        icon: const Icon(Icons.share, size: 18),
                                      ),
                                      IconButton.filledTonal(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            caliyor ? _durdur() : _indeksiCal(i),
                                        icon: Icon(
                                          caliyor ? Icons.stop : Icons.volume_up,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_mod != OkumaModu.sadeceMeal) ...[
                                    const SizedBox(height: 6),
                                    caliyor
                                        ? _CanliAyetOkumaWidget(
                                            player: _player,
                                            metin: a.tecvidliArapca,
                                            yaziBoyutu: _yaziBoyutu,
                                            koyuMod: koyu,
                                            metinRengi: cs.onSurface,
                                            tecvidRenkli: _tecvidRenkli,
                                          )
                                        : RichText(
                                            textDirection: TextDirection.rtl,
                                            text: TextSpan(
                                              style: TextStyle(
                                                fontFamily: 'MushafNaskh',
                                                fontSize: _yaziBoyutu,
                                                height: 2.15,
                                                color: cs.onSurface,
                                              ),
                                              children: TecvidParser.parse(
                                                metin: a.tecvidliArapca,
                                                tecvidAktif: _tecvidRenkli,
                                                koyuMod: koyu,
                                              ),
                                            ),
                                          ),
                                  ],
                                  if ((_mod == OkumaModu.arapcaOkunus ||
                                          _mod == OkumaModu.hepsi) &&
                                      a.okunus.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      a.okunus,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontStyle: FontStyle.italic,
                                            color: cs.primary,
                                            height: 1.45,
                                          ),
                                    ),
                                  ],
                                  if (_mod == OkumaModu.arapcaMeal ||
                                      _mod == OkumaModu.sadeceMeal ||
                                      _mod == OkumaModu.hepsi) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      a.meal,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(height: 1.5),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
        ),

        // Premium Alt Ses Oynatıcı Dock
        if (!_yukleniyor && _ayetler.isNotEmpty)
          _SesOynaticiDock(
            player: _player,
            caliyor: _calanIndex != null,
            baslik: dockBaslik,
            kariKodu: _kariKodu,
            hiz: _hiz,
            tekrar: _tekrar,
            ilerleme: sesIlerleme,
            onOnceki: () {
              final hedef = (_calanIndex ?? 1) - 1;
              if (hedef >= 0) _indeksiCal(hedef);
            },
            onOynatDurdur: () =>
                _calanIndex != null ? _durdur() : _indeksiCal(0),
            onSonraki: () {
              final hedef = (_calanIndex ?? -1) + 1;
              if (hedef < _ayetler.length) _indeksiCal(hedef);
            },
            onHizDegistir: _hizDegistir,
            onTekrarDegistir: _tekrarDegistir,
            onKariSec: _kariDegistir,
          ),
      ],
    );
  }
}

// ---------------- SURE DETAY EKRANI (TECVİDLİ + 4 MOD + PREMIUM DOCK) ----------------

class SureDetayEkrani extends StatefulWidget {
  final SureOzet sure;
  const SureDetayEkrani({super.key, required this.sure});

  @override
  State<SureDetayEkrani> createState() => _SureDetayEkraniState();
}

class _SureDetayEkraniState extends State<SureDetayEkrani> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  List<(int, int, String, String, String)> _ayetler = [];
  bool _yukleniyor = true;
  String? _hata;
  double _yaziBoyutu = 24;
  double _hiz = 1.0;
  int _tekrar = 1;
  int _mevcutTekrarSayac = 0;
  bool _tecvidRenkli = true;
  OkumaModu _mod = OkumaModu.arapcaMeal;
  String _mealKodu = 'tr.diyanet';
  String _kariKodu = 'ar.alafasy';
  int? _calanIndex;

  @override
  void initState() {
    super.initState();
    _baslat();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (!mounted || _calanIndex == null) return;
      _mevcutTekrarSayac++;
      if (_mevcutTekrarSayac < _tekrar) {
        _indeksiCal(_calanIndex!, sayaciSifirla: false);
        return;
      }
      final sonraki = _calanIndex! + 1;
      if (sonraki < _ayetler.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  Future<void> _baslat() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _mealKodu = prefs.getString('kuran_meal_kodu') ?? 'tr.diyanet';
      _kariKodu = prefs.getString('kuran_kari_kodu') ?? 'ar.alafasy';
      _hiz = prefs.getDouble('kuran_ses_hizi') ?? 1.0;
      _tecvidRenkli = prefs.getBool('kuran_tecvid') ?? true;
    });
    await _yukle();
  }

  @override
  void dispose() {
    _bitisSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _indeksiCal(int index, {bool sayaciSifirla = true}) async {
    if (index < 0 || index >= _ayetler.length) return;
    if (sayaciSifirla) _mevcutTekrarSayac = 0;
    final globalNo = _ayetler[index].$1;
    try {
      setState(() => _calanIndex = index);
      await kariSesOynat(_player, _kariKodu, globalNo, sonrakiGlobalNo: (index + 1 < _ayetler.length) ? _ayetler[index + 1].$1 : null);
      await _player.setPlaybackRate(_hiz);
    } catch (_) {
      if (mounted) {
        setState(() => _calanIndex = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ses oynatılamadı, interneti kontrol edin.')),
        );
      }
    }
  }

  Future<void> _durdur() async {
    await _player.stop();
    if (mounted) setState(() => _calanIndex = null);
  }

  Future<void> _hizDegistir() async {
    final idx = oynatmaHizlari.indexOf(_hiz);
    final yeni = oynatmaHizlari[(idx + 1) % oynatmaHizlari.length];
    setState(() => _hiz = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('kuran_ses_hizi', yeni);
    if (_calanIndex != null) await _player.setPlaybackRate(yeni);
  }

  void _tekrarDegistir() {
    final idx = tekrarSecenekleri.indexOf(_tekrar);
    if (!mounted) return;
    setState(() => _tekrar = tekrarSecenekleri[(idx + 1) % tekrarSecenekleri.length]);
  }

  Future<void> _kariDegistir(String kod) async {
    setState(() => _kariKodu = kod);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kuran_kari_kodu', kod);
    if (_calanIndex != null) await _indeksiCal(_calanIndex!);
  }

  Future<void> _yukle() async {
    if (!mounted) return;
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final url =
          'https://api.alquran.cloud/v1/surah/${widget.sure.numara}/editions/quran-tajweed,en.transliteration,$_mealKodu';
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final editions = json['data'] as List<dynamic>;
        final arapca = editions[0]['ayahs'] as List<dynamic>;
        final okunus = editions[1]['ayahs'] as List<dynamic>;
        final meal = editions[2]['ayahs'] as List<dynamic>;
        final liste = <(int, int, String, String, String)>[];
        for (int i = 0; i < arapca.length; i++) {
          liste.add((
            arapca[i]['number'] as int,
            arapca[i]['numberInSurah'] as int,
            arapca[i]['text'] as String,
            okunus[i]['text'] as String,
            meal[i]['text'] as String,
          ));
        }
        setState(() {
          _ayetler = liste;
          _yukleniyor = false;
        });
      } else {
        setState(() {
          _hata = 'Sure yüklenemedi.';
          _yukleniyor = false;
        });
      }
    } catch (_) {
      setState(() {
        _hata = 'İnternet bağlantınızı kontrol edin.';
        _yukleniyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final sureAd = sureTurkceAdi(widget.sure.numara, widget.sure.turkceAd);
    final ilerleme = (_calanIndex != null && _ayetler.isNotEmpty)
        ? (_calanIndex! + 1) / _ayetler.length
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.sure.numara}. $sureAd Suresi'),
        actions: [
          IconButton(
            onPressed: () => TecvidParser.renkRehberiGoster(context),
            icon: const Icon(Icons.palette_outlined),
            tooltip: 'Tecvid renk rehberi',
          ),
          PopupMenuButton<String>(
            tooltip: 'Meal dili seç',
            icon: const Icon(Icons.language),
            onSelected: (kod) async {
              setState(() => _mealKodu = kod);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('kuran_meal_kodu', kod);
              await _yukle();
            },
            itemBuilder: (_) => mealDilleri
                .map((d) => PopupMenuItem(value: d.$1, child: Text(d.$2)))
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Araç çubuğu
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    Icons.auto_stories_outlined,
                    size: 16,
                    color: _mod == OkumaModu.sadeceArapca
                        ? const Color(0xFFB8891E)
                        : null,
                  ),
                  label: const Text('Kitap Modu'),
                  selected: _mod == OkumaModu.sadeceArapca,
                  onSelected: (v) {
                    setState(() {
                      _mod = v ? OkumaModu.sadeceArapca : OkumaModu.arapcaMeal;
                    });
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: Icon(
                    Icons.palette_outlined,
                    size: 16,
                    color: _tecvidRenkli ? const Color(0xFFDC2626) : null,
                  ),
                  label: const Text('Tecvid Renkli'),
                  selected: _tecvidRenkli,
                  onSelected: (v) async {
                    setState(() => _tecvidRenkli = v);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('kuran_tecvid', v);
                  },
                ),
                const SizedBox(width: 8),
                PopupMenuButton<OkumaModu>(
                  tooltip: 'Görünüm modu',
                  onSelected: (m) => setState(() => _mod = m),
                  itemBuilder: (_) => OkumaModu.values
                      .map((m) => PopupMenuItem(value: m, child: Text(m.etiket)))
                      .toList(),
                  child: Chip(
                    avatar: const Icon(Icons.visibility_outlined, size: 16),
                    label: Text(_mod.etiket, style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(
                    () => _yaziBoyutu = (_yaziBoyutu - 2).clamp(18, 38),
                  ),
                  icon: const Icon(Icons.text_decrease),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(
                    () => _yaziBoyutu = (_yaziBoyutu + 2).clamp(18, 38),
                  ),
                  icon: const Icon(Icons.text_increase),
                ),
              ],
            ),
          ),
          Expanded(
            child: _yukleniyor
                ? const Center(child: CircularProgressIndicator())
                : _hata != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_hata!),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _yukle,
                              child: const Text('Tekrar Dene'),
                            ),
                          ],
                        ),
                      )
                    : _mod == OkumaModu.sadeceArapca
                        ? KitapMushafSayfasi(
                            ayetler: _ayetler
                                .map(
                                  (a) => KitapAyetVerisi(
                                    sureNo: widget.sure.numara,
                                    sureAdi: sureAd,
                                    ayetNo: a.$2,
                                    tecvidliArapca: a.$3,
                                  ),
                                )
                                .toList(),
                            ustSolBaslik: '${widget.sure.numara}. Sure',
                            ustSagBaslik: '$sureAd Suresi',
                            altSayfaEtiketi: '${_ayetler.length} Ayet',
                            yaziBoyutu: _yaziBoyutu,
                            tecvidRenkli: _tecvidRenkli,
                            calanIndex: _calanIndex,
                          player: _player,
                          onAyetDokun: _indeksiCal,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                            itemCount: _ayetler.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              final (_, no, ar, ok, tr) = _ayetler[i];
                              final caliyor = _calanIndex == i;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: caliyor
                                      ? cs.primaryContainer
                                      : cs.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                          color: caliyor
                                              ? const Color(0xFFC59B27)
                                              : Colors.transparent,
                                          width: 1.8,
                                        ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: cs.primary,
                                          child: Text(
                                            '$no',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: cs.onPrimary,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => paylasimKartiGoster(
                                            context: context,
                                            kategori: '$sureAd Suresi',
                                            arapca: TecvidParser.temizle(ar),
                                            metin: tr,
                                            kaynak: '$sureAd, $no',
                                          ),
                                          icon: const Icon(Icons.share, size: 18),
                                          tooltip: 'Kart olarak paylaş',
                                        ),
                                        IconButton.filledTonal(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () =>
                                              caliyor ? _durdur() : _indeksiCal(i),
                                          icon: Icon(
                                            caliyor
                                                ? Icons.stop
                                                : Icons.volume_up,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (_mod != OkumaModu.sadeceMeal) ...[
                                      const SizedBox(height: 8),
                                      caliyor
                                          ? _CanliAyetOkumaWidget(
                                              player: _player,
                                              metin: ar,
                                              yaziBoyutu: _yaziBoyutu,
                                              koyuMod: koyu,
                                              metinRengi: cs.onSurface,
                                              tecvidRenkli: _tecvidRenkli,
                                            )
                                          : RichText(
                                              textDirection: TextDirection.rtl,
                                              text: TextSpan(
                                                style: TextStyle(
                                                  fontFamily: 'MushafNaskh',
                                                  fontSize: _yaziBoyutu,
                                                  height: 2.15,
                                                  color: cs.onSurface,
                                                ),
                                                children: TecvidParser.parse(
                                                  metin: ar,
                                                  tecvidAktif: _tecvidRenkli,
                                                  koyuMod: koyu,
                                                ),
                                              ),
                                            ),
                                    ],
                                    if ((_mod == OkumaModu.arapcaOkunus ||
                                            _mod == OkumaModu.hepsi) &&
                                        ok.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        ok,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontStyle: FontStyle.italic,
                                              color: cs.primary,
                                              height: 1.45,
                                            ),
                                      ),
                                    ],
                                    if (_mod == OkumaModu.arapcaMeal ||
                                        _mod == OkumaModu.sadeceMeal ||
                                        _mod == OkumaModu.hepsi) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        tr,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(height: 1.5),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
          ),
          if (!_yukleniyor && _ayetler.isNotEmpty)
            _SesOynaticiDock(
            player: _player,
              caliyor: _calanIndex != null,
              baslik: _calanIndex != null
                  ? '$sureAd • ${_ayetler[_calanIndex!].$2}. Ayet'
                  : '$sureAd Suresi (${_ayetler.length} Ayet)',
              kariKodu: _kariKodu,
              hiz: _hiz,
              tekrar: _tekrar,
              ilerleme: ilerleme,
              onOnceki: () {
                final hedef = (_calanIndex ?? 1) - 1;
                if (hedef >= 0) _indeksiCal(hedef);
              },
              onOynatDurdur: () =>
                  _calanIndex != null ? _durdur() : _indeksiCal(0),
              onSonraki: () {
                final hedef = (_calanIndex ?? -1) + 1;
                if (hedef < _ayetler.length) _indeksiCal(hedef);
              },
              onHizDegistir: _hizDegistir,
              onTekrarDegistir: _tekrarDegistir,
              onKariSec: _kariDegistir,
            ),
        ],
      ),
    );
  }
}

// ---------------- CÜZ DETAY EKRANI ----------------

class CuzDetayEkrani extends StatefulWidget {
  final int cuzNo;
  const CuzDetayEkrani({super.key, required this.cuzNo});

  @override
  State<CuzDetayEkrani> createState() => _CuzDetayEkraniState();
}

class _CuzDetayEkraniState extends State<CuzDetayEkrani> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _bitisSub;
  List<(int, String, int, String)> _ayetler = [];
  bool _yukleniyor = true;
  String? _hata;
  int? _calanIndex;
  double _hiz = 1.0;
  int _tekrar = 1;
  int _mevcutTekrarSayac = 0;
  String _kariKodu = 'ar.alafasy';

  @override
  void initState() {
    super.initState();
    _baslat();
    _bitisSub = _player.onPlayerComplete.listen((_) {
      if (!mounted || _calanIndex == null) return;
      _mevcutTekrarSayac++;
      if (_mevcutTekrarSayac < _tekrar) {
        _indeksiCal(_calanIndex!, sayaciSifirla: false);
        return;
      }
      final sonraki = _calanIndex! + 1;
      if (sonraki < _ayetler.length) {
        _indeksiCal(sonraki);
      } else {
        setState(() => _calanIndex = null);
      }
    });
  }

  Future<void> _baslat() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _hiz = prefs.getDouble('kuran_ses_hizi') ?? 1.0;
      _kariKodu = prefs.getString('kuran_kari_kodu') ?? 'ar.alafasy';
    });
    await _yukle();
  }

  @override
  void dispose() {
    _bitisSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    try {
      final url =
          'https://api.alquran.cloud/v1/juz/${widget.cuzNo}/quran-uthmani';
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final ayahs = (json['data']['ayahs'] as List<dynamic>);
        if (!mounted) return;
        setState(() {
          _ayetler = ayahs.map((a) {
            final sNo = a['surah']['number'] as int;
            return (
              a['number'] as int,
              sureTurkceAdi(sNo, a['surah']['englishName'] as String),
              a['numberInSurah'] as int,
              a['text'] as String,
            );
          }).toList();
          _yukleniyor = false;
        });
      } else {
        setState(() {
          _hata = 'Cüz yüklenemedi.';
          _yukleniyor = false;
        });
      }
    } catch (_) {
      setState(() {
        _hata = 'İnternet bağlantınızı kontrol edin.';
        _yukleniyor = false;
      });
    }
  }

  Future<void> _indeksiCal(int index, {bool sayaciSifirla = true}) async {
    if (index < 0 || index >= _ayetler.length) return;
    if (sayaciSifirla) _mevcutTekrarSayac = 0;
    final globalNo = _ayetler[index].$1;
    setState(() => _calanIndex = index);
    await kariSesOynat(_player, _kariKodu, globalNo, sonrakiGlobalNo: (index + 1 < _ayetler.length) ? _ayetler[index + 1].$1 : null);
    await _player.setPlaybackRate(_hiz);
  }

  Future<void> _durdur() async {
    await _player.stop();
    if (mounted) setState(() => _calanIndex = null);
  }

  Future<void> _hizDegistir() async {
    final idx = oynatmaHizlari.indexOf(_hiz);
    final yeni = oynatmaHizlari[(idx + 1) % oynatmaHizlari.length];
    setState(() => _hiz = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('kuran_ses_hizi', yeni);
    if (_calanIndex != null) await _player.setPlaybackRate(yeni);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ilerleme = (_calanIndex != null && _ayetler.isNotEmpty)
        ? (_calanIndex! + 1) / _ayetler.length
        : 0.0;

    return Scaffold(
      appBar: AppBar(title: Text('${widget.cuzNo}. Cüz (Sesli)')),
      body: Column(
        children: [
          Expanded(
            child: _yukleniyor
                ? const Center(child: CircularProgressIndicator())
                : _hata != null
                    ? Center(child: Text(_hata!))
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _ayetler.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final (_, sureAd, no, ar) = _ayetler[i];
                          final caliyor = _calanIndex == i;
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: caliyor
                                  ? cs.primaryContainer
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                      color: caliyor
                                          ? const Color(0xFFC59B27)
                                          : Colors.transparent,
                                      width: 1.6,
                                    ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '$sureAd • $no',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: cs.primary,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          caliyor ? _durdur() : _indeksiCal(i),
                                      icon: Icon(
                                        caliyor ? Icons.stop : Icons.volume_up,
                                      ),
                                    ),
                                  ],
                                ),
                                caliyor
                                    ? _CanliAyetOkumaWidget(
                                        player: _player,
                                        metin: ar,
                                        yaziBoyutu: 22,
                                        koyuMod: Theme.of(context).brightness ==
                                            Brightness.dark,
                                        metinRengi: cs.onSurface,
                                      )
                                    : Text(
                                        ar,
                                        textDirection: TextDirection.rtl,
                                        style: const TextStyle(
                                          fontFamily: 'MushafNaskh',
                                          fontSize: 23,
                                          height: 2.15,
                                        ),
                                      ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          if (!_yukleniyor && _ayetler.isNotEmpty)
            _SesOynaticiDock(
            player: _player,
              caliyor: _calanIndex != null,
              baslik: _calanIndex != null
                  ? '${_ayetler[_calanIndex!].$2} • ${_ayetler[_calanIndex!].$3}. Ayet'
                  : '${widget.cuzNo}. Cüz (${_ayetler.length} Ayet)',
              kariKodu: _kariKodu,
              hiz: _hiz,
              tekrar: _tekrar,
              ilerleme: ilerleme,
              onOnceki: () {
                final hedef = (_calanIndex ?? 1) - 1;
                if (hedef >= 0) _indeksiCal(hedef);
              },
              onOynatDurdur: () =>
                  _calanIndex != null ? _durdur() : _indeksiCal(0),
              onSonraki: () {
                final hedef = (_calanIndex ?? -1) + 1;
                if (hedef < _ayetler.length) _indeksiCal(hedef);
              },
              onHizDegistir: _hizDegistir,
              onTekrarDegistir: () {
                final idx = tekrarSecenekleri.indexOf(_tekrar);
                setState(() => _tekrar =
                    tekrarSecenekleri[(idx + 1) % tekrarSecenekleri.length]);
              },
              onKariSec: (kod) async {
                setState(() => _kariKodu = kod);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('kuran_kari_kodu', kod);
                if (_calanIndex != null) await _indeksiCal(_calanIndex!);
              },
            ),
        ],
      ),
    );
  }
}
