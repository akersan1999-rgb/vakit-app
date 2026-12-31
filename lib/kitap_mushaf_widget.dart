import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'tecvid_parser.dart';
import 'tecvid_rehberi_ekrani.dart';

class KitapAyetVerisi {
  final int sureNo;
  final String sureAdi;
  final int ayetNo;
  final String tecvidliArapca;

  const KitapAyetVerisi({
    required this.sureNo,
    required this.sureAdi,
    required this.ayetNo,
    required this.tecvidliArapca,
  });
}

String _kitapArapcaRakam(int n) {
  const rakamlar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) {
    final d = int.tryParse(c);
    return d != null ? rakamlar[d] : c;
  }).join();
}

/// Mushaf metni; çalan yeri ekranda tutar (otomatik takip).
class OkTakipliMetin extends StatefulWidget {
  final TextSpan textSpan;
  final TextAlign textAlign;
  final bool okAktif;
  final int aktifBaslangic;
  final int aktifUzunluk;
  final double ilerleme;
  final bool koyuMod;

  const OkTakipliMetin({
    super.key,
    required this.textSpan,
    this.textAlign = TextAlign.right,
    required this.okAktif,
    required this.aktifBaslangic,
    required this.aktifUzunluk,
    required this.ilerleme,
    required this.koyuMod,
  });

  @override
  State<OkTakipliMetin> createState() => _OkTakipliMetinState();
}

class _OkTakipliMetinState extends State<OkTakipliMetin> {
  final GlobalKey _metinKey = GlobalKey();
  ScrollPosition? _konum;
  DateTime? _sonElleKaydirma;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final yeni = Scrollable.maybeOf(context)?.position;
    if (yeni != _konum) {
      _konum?.removeListener(_kaydirmaIzle);
      _konum = yeni;
      _konum?.addListener(_kaydirmaIzle);
    }
  }

  @override
  void dispose() {
    _konum?.removeListener(_kaydirmaIzle);
    super.dispose();
  }

  // Kullanıcı elle kaydırınca takip birkaç saniye bekler.
  void _kaydirmaIzle() {
    if (_konum!.userScrollDirection != ScrollDirection.idle) {
      _sonElleKaydirma = DateTime.now();
    }
  }

  void _takipEt() {
    if (!mounted || !widget.okAktif || widget.aktifUzunluk <= 0) return;
    final elle = _sonElleKaydirma;
    if (elle != null && DateTime.now().difference(elle).inSeconds < 4) return;

    final kaydirilan = Scrollable.maybeOf(context);
    final konum = _konum;
    if (kaydirilan == null || konum == null || konum.axis != Axis.vertical) {
      return;
    }
    final metin = _metinKey.currentContext?.findRenderObject();
    final gorunum = kaydirilan.context.findRenderObject();
    if (metin is! RenderParagraph || gorunum is! RenderBox) return;

    final uzunluk = widget.textSpan.toPlainText().length;
    if (uzunluk == 0) return;
    final yer = (widget.aktifBaslangic +
            (widget.ilerleme.clamp(0.0, 0.999) * widget.aktifUzunluk).floor())
        .clamp(0, uzunluk - 1)
        .toInt();
    final kutular = metin.getBoxesForSelection(
      TextSelection(baseOffset: yer, extentOffset: yer + 1),
    );
    if (kutular.isEmpty) return;

    final ust = metin
        .localToGlobal(Offset(0, kutular.first.top), ancestor: gorunum)
        .dy;
    final alt = ust + (kutular.first.bottom - kutular.first.top);
    final yukseklik = gorunum.size.height;
    // Satır rahat görünür bölgedeyse hiç kaydırma.
    if (ust >= yukseklik * 0.06 && alt <= yukseklik * 0.80) return;

    final hedef = (konum.pixels + ust - yukseklik * 0.25)
        .clamp(konum.minScrollExtent, konum.maxScrollExtent)
        .toDouble();
    if ((hedef - konum.pixels).abs() < 4) return;
    konum.animateTo(
      hedef,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.okAktif) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _takipEt());
    }
    return RichText(
      key: _metinKey,
      textDirection: TextDirection.rtl,
      textAlign: widget.textAlign,
      text: widget.textSpan,
    );
  }
}

/// Zarif, sıfır titremeli, üstte kaba kutular olmadan saf Medine Mushafı görünümü.
class KitapMushafSayfasi extends StatefulWidget {
  final List<KitapAyetVerisi> ayetler;
  final String ustSolBaslik;
  final String ustSagBaslik;
  final String altSayfaEtiketi;
  final double yaziBoyutu;
  final bool tecvidRenkli;
  final int? calanIndex;
  final AudioPlayer? player;
  final VoidCallback? onOncekiSayfa;
  final VoidCallback? onSonrakiSayfa;
  final void Function(int index)? onAyetDokun;
  final bool beyazKagit;
  final bool ayracAktif;
  final VoidCallback? onAyracDokun;

  const KitapMushafSayfasi({
    super.key,
    required this.ayetler,
    required this.ustSolBaslik,
    required this.ustSagBaslik,
    required this.altSayfaEtiketi,
    required this.yaziBoyutu,
    required this.tecvidRenkli,
    this.calanIndex,
    this.player,
    this.onOncekiSayfa,
    this.onSonrakiSayfa,
    this.onAyetDokun,
    this.beyazKagit = true,
    this.ayracAktif = false,
    this.onAyracDokun,
  });

  @override
  State<KitapMushafSayfasi> createState() => _KitapMushafSayfasiState();
}

class _KitapMushafSayfasiState extends State<KitapMushafSayfasi> {
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  Duration _pozisyon = Duration.zero;
  Duration _sure = Duration.zero;
  int _sonKelimeAdimi = -1;

  // Üstte şık, çakışmayan yüzen Tecvid bilgi kartı
  String? _tecvidAd;
  String? _tecvidAciklama;
  Color _tecvidRenk = const Color(0xFFF0C75E);
  Timer? _tecvidTimer;
  final TransformationController _zoomCtrl = TransformationController();
  double _zoomScale = 1.0;

  @override
  void initState() {
    super.initState();
    _dinleyiciBagla();
  }

  void _dinleyiciBagla() {
    _posSub?.cancel();
    _durSub?.cancel();
    final p = widget.player;
    if (p == null) return;
    p.getDuration().then((d) {
      if (mounted && d != null && d.inMilliseconds > 0) _sure = d;
    }).catchError((_) {});
    _posSub = p.onPositionChanged.listen((d) {
      if (!mounted || widget.calanIndex == null) return;
      _pozisyon = d;
      if (_sure.inMilliseconds <= 0) {
        p.getDuration().then((dur) {
          if (mounted && dur != null && dur.inMilliseconds > 0) {
            _sure = dur;
          }
        }).catchError((_) {});
      }
      // Yalnızca aktif kelime adımı değiştiğinde yenile — gereksiz rebuild ve titreme sıfır!
      final adim = (_canliIlerleme * 48).floor();
      if (adim != _sonKelimeAdimi) {
        _sonKelimeAdimi = adim;
        setState(() {});
      }
    });
    _durSub = p.onDurationChanged.listen((d) {
      if (mounted && d.inMilliseconds > 0) _sure = d;
    });
  }

  @override
  void didUpdateWidget(covariant KitapMushafSayfasi oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player != widget.player) {
      _dinleyiciBagla();
    }
    if (oldWidget.calanIndex != widget.calanIndex) {
      _pozisyon = Duration.zero;
      _sure = Duration.zero;
      _sonKelimeAdimi = -1;
      _sonIlerleme = 0.0;
      widget.player?.getDuration().then((d) {
        if (mounted && d != null && d.inMilliseconds > 0) _sure = d;
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _tecvidTimer?.cancel();
    _zoomCtrl.dispose();
    super.dispose();
  }

  void _tecvidBildirimGoster(String ad, String aciklama, Color renk) {
    if (!mounted) return;
    _tecvidTimer?.cancel();
    setState(() {
      _tecvidAd = ad;
      _tecvidAciklama = aciklama;
      _tecvidRenk = renk;
    });
    _tecvidTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _tecvidAd = null;
          _tecvidAciklama = null;
        });
      }
    });
  }

  double _sonIlerleme = 0.0;

  double get _canliIlerleme {
    if (_pozisyon.inMilliseconds <= 0) return 0.0;
    int etkiliMs = _sure.inMilliseconds;
    if (etkiliMs <= 0 && widget.calanIndex != null && widget.calanIndex! < widget.ayetler.length) {
      final kelimeler = widget.ayetler[widget.calanIndex!].tecvidliArapca.trim().split(RegExp(r'\s+')).length;
      etkiliMs = (kelimeler * 820).clamp(2800, 48000);
    }
    if (etkiliMs <= 0) return 0.0;
    final ham = (_pozisyon.inMilliseconds / etkiliMs).clamp(0.0, 1.0);
    // Süre geç geldiğinde ok/vurguda geriye sıçrama ve kayma olmasın (monoton akış)
    if (ham > _sonIlerleme || _pozisyon.inMilliseconds < 250) {
      _sonIlerleme = ham;
    }
    return _sonIlerleme;
  }

  @override
  Widget build(BuildContext context) {
    final koyuTema = Theme.of(context).brightness == Brightness.dark;
    final beyazMod = widget.beyazKagit;
    final koyu = beyazMod ? false : koyuTema;
    final kagitAcik = beyazMod
        ? const Color(0xFFFFFFFF)
        : (koyu ? const Color(0xFF151C18) : const Color(0xFFFDF8EB));
    final kagitKenar = beyazMod
        ? const Color(0xFFF7F7F7)
        : (koyu ? const Color(0xFF0E1411) : const Color(0xFFF3E9CE));
    final altin = beyazMod
        ? const Color(0xFFB08A2E)
        : (koyu ? const Color(0xFFE5C158) : const Color(0xFFB58922));
    final zumrut = beyazMod
        ? const Color(0xFF0B5D4B)
        : (koyu ? const Color(0xFF5EEAD4) : const Color(0xFF0B5D4B));
    final metinRengi = beyazMod
        ? const Color(0xFF111111)
        : (koyu ? const Color(0xFFF6F2E8) : const Color(0xFF171D1A));
    final yatayKaydirmaAktif =
        widget.onOncekiSayfa != null || widget.onSonrakiSayfa != null;

    return Stack(
      children: [
        GestureDetector(
          // Arapça Mushaf yönü: soldan sağa kaydırma (v > 0) sonraki sayfa, sağdan sola (v < 0) önceki sayfa.
          // Tam ekran PageView içinde callback null olduğunda sürüklemeyi çalmaz.
          onHorizontalDragEnd: yatayKaydirmaAktif && _zoomScale <= 1.02
              ? (details) {
                  final v = details.primaryVelocity ?? 0;
                  if (v.abs() < 260) return;
                  if (v > 0 && widget.onSonrakiSayfa != null) {
                    widget.onSonrakiSayfa!();
                  } else if (v < 0 && widget.onOncekiSayfa != null) {
                    widget.onOncekiSayfa!();
                  }
                }
              : null,
          child: InteractiveViewer(
            transformationController: _zoomCtrl,
            minScale: 1.0,
            maxScale: 3.0,
            panEnabled: _zoomScale > 1.02,
            onInteractionEnd: (_) {
              final s = _zoomCtrl.value.getMaxScaleOnAxis();
              if ((s - _zoomScale).abs() > 0.02 && mounted) {
                setState(() => _zoomScale = s);
              }
            },
            child: SingleChildScrollView(
            key: ValueKey(widget.altSayfaEtiketi),
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 14),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: koyu ? 0.45 : 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [kagitKenar, kagitAcik, kagitAcik, kagitKenar],
                  stops: const [0.0, 0.05, 0.95, 1.0],
                ),
                border: Border.all(
                  color: altin.withValues(alpha: 0.65),
                  width: 1.5,
                ),
              ),
              child: CustomPaint(
                painter: _TezhipCercevePainter(altin: altin),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Zarif, kutusuz Medine Mushafı üst bilgi satırı
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.ustSolBaslik,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: altin.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '❖',
                              style: TextStyle(color: altin, fontSize: 11),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              widget.ustSagBaslik,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: altin,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            tooltip: 'Tecvid & Vakıf Rehberi',
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TecvidRehberiEkrani(),
                              ),
                            ),
                            icon: Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                              color: altin,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              altin.withValues(alpha: 0.05),
                              altin.withValues(alpha: 0.7),
                              altin.withValues(alpha: 0.05),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._bolumleriOlustur(
                        koyu: koyu,
                        altin: altin,
                        zumrut: zumrut,
                        metinRengi: metinRengi,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              altin.withValues(alpha: 0.05),
                              altin.withValues(alpha: 0.7),
                              altin.withValues(alpha: 0.05),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          '— ${widget.altSayfaEtiketi} —',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: koyu ? const Color(0xFFFFD54F) : zumrut,
                          ),
                        ),
                      ),
                      if (widget.onOncekiSayfa != null ||
                          widget.onSonrakiSayfa != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Sayfa çevirmek için kaydırın • Dinlemek için ayet numarasına dokunun',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: metinRengi.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
        // Sağ üst köşe şerit ayraç (son okunan sayfayı işaretlemek için)
        if (widget.onAyracDokun != null)
          Positioned(
            top: 2,
            right: 22,
            child: GestureDetector(
              onTap: widget.onAyracDokun,
              behavior: HitTestBehavior.opaque,
              child: Tooltip(
                message: widget.ayracAktif
                    ? 'Ayracı Kaldır'
                    : 'Bu Sayfaya Ayraç Koy',
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 30,
                  height: widget.ayracAktif ? 44 : 34,
                  decoration: BoxDecoration(
                    color: widget.ayracAktif
                        ? const Color(0xFFC62828)
                        : altin.withValues(alpha: 0.22),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                    boxShadow: widget.ayracAktif
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    widget.ayracAktif
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 18,
                    color: widget.ayracAktif ? Colors.white : altin,
                  ),
                ),
              ),
            ),
          ),

        // Yüzen şık Tecvid Kuralı Kartı (alt oynatıcıyla çakışmaz)
        if (_tecvidAd != null)
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF07251E).withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _tecvidRenk, width: 1.3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: _tecvidRenk,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _tecvidAd!,
                            style: const TextStyle(
                              color: Color(0xFFFFE082),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tecvidAciklama ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                      onPressed: () => setState(() {
                        _tecvidAd = null;
                        _tecvidAciklama = null;
                      }),
                      icon: const Icon(Icons.close, color: Colors.white70, size: 17),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _bolumleriOlustur({
    required bool koyu,
    required Color altin,
    required Color zumrut,
    required Color metinRengi,
  }) {
    final widgetlar = <Widget>[];
    final mevcutParagraf = <InlineSpan>[];
    int paragrafMetinUzunlugu = 0;
    int? aktifBaslangic;
    int aktifUzunluk = 0;

    void paragrafiEkle() {
      if (mevcutParagraf.isEmpty) return;
      final rootSpan = TextSpan(
        style: TextStyle(
          fontFamily: 'MushafNaskh',
          fontSize: widget.yaziBoyutu,
          height: 2.3,
          color: metinRengi,
        ),
        children: List<InlineSpan>.of(mevcutParagraf),
      );
      widgetlar.add(
        OkTakipliMetin(
          textSpan: rootSpan,
          textAlign: TextAlign.justify,
          okAktif: aktifBaslangic != null && aktifUzunluk > 0,
          aktifBaslangic: aktifBaslangic ?? 0,
          aktifUzunluk: aktifUzunluk,
          ilerleme: _canliIlerleme,
          koyuMod: koyu,
        ),
      );
      mevcutParagraf.clear();
      paragrafMetinUzunlugu = 0;
      aktifBaslangic = null;
      aktifUzunluk = 0;
    }

    for (int i = 0; i < widget.ayetler.length; i++) {
      final a = widget.ayetler[i];
      if (a.ayetNo == 1) {
        paragrafiEkle();
        widgetlar.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: koyu
                    ? [const Color(0xFF0E4D3E), const Color(0xFF062920)]
                    : [const Color(0xFF0B5D4B), const Color(0xFF073A2F)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: altin.withValues(alpha: 0.8), width: 1.2),
            ),
            child: Column(
              children: [
                Text(
                  '﴿ ${a.sureAdi} Suresi ﴾',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
                if (a.sureNo != 1 && a.sureNo != 9) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'MushafNaskh',
                      color: Colors.white,
                      fontSize: 19,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }

      final aktif = widget.calanIndex == i;
      final temizAyet = TecvidParser.basBesmeleTemizle(
        a.sureNo,
        a.ayetNo,
        a.tecvidliArapca,
      );

      final List<TextSpan> ayetSpanlari;
      if (aktif) {
        ayetSpanlari = TecvidParser.parseKelimeTakip(
          metin: temizAyet,
          ilerleme: _canliIlerleme,
          koyuMod: koyu,
          tecvidAktif: widget.tecvidRenkli,
          onTecvidDokun: _tecvidBildirimGoster,
        );
      } else {
        ayetSpanlari = TecvidParser.parse(
          metin: temizAyet,
          tecvidAktif: widget.tecvidRenkli,
          koyuMod: koyu,
          aktifVurgu: false,
          onTecvidDokun: _tecvidBildirimGoster,
        );
      }

      final ayetMetinUzunlugu = ayetSpanlari.fold<int>(
        0,
        (sum, s) => sum + (s.text?.length ?? 0),
      );
      if (aktif) {
        aktifBaslangic = paragrafMetinUzunlugu;
        aktifUzunluk = ayetMetinUzunlugu;
      }
      mevcutParagraf.addAll(ayetSpanlari);
      paragrafMetinUzunlugu += ayetMetinUzunlugu;

      final idx = i;
      final rozetMetni = ' ﴿${_kitapArapcaRakam(a.ayetNo)}﴾ ';
      mevcutParagraf.add(
        TextSpan(
          text: rozetMetni,
          recognizer: widget.onAyetDokun != null
              ? (TapGestureRecognizer()..onTap = () => widget.onAyetDokun!(idx))
              : null,
          style: TextStyle(
            fontFamily: 'MushafNaskh',
            // SABİT fontSize — aktif ayet değişirken satır kayması ve titreme ASLA olmaz!
            fontSize: widget.yaziBoyutu * 0.80,
            color: aktif ? const Color(0xFFE53935) : altin,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      paragrafMetinUzunlugu += rozetMetni.length;
    }

    paragrafiEkle();
    return widgetlar;
  }
}

class _TezhipCercevePainter extends CustomPainter {
  final Color altin;

  const _TezhipCercevePainter({required this.altin});

  @override
  void paint(Canvas canvas, Size size) {
    final icCerceve = Paint()
      ..color = altin.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
      const Radius.circular(13),
    );
    canvas.drawRRect(rect, icCerceve);
  }

  @override
  bool shouldRepaint(covariant _TezhipCercevePainter oldDelegate) =>
      oldDelegate.altin != altin;
}

/// Sade, yer kaplamayan ince okuma ilerleme çubuğu.
class CanliOkumaCubugu extends StatelessWidget {
  final double ilerleme;
  final bool koyuMod;

  const CanliOkumaCubugu({
    super.key,
    required this.ilerleme,
    required this.koyuMod,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: ilerleme.clamp(0.0, 1.0),
        minHeight: 4,
        backgroundColor: koyuMod ? Colors.white12 : Colors.black12,
        valueColor: const AlwaysStoppedAnimation(Color(0xFFE0AE38)),
      ),
    );
  }
}
