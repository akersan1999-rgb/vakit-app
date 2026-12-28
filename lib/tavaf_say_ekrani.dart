import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tema.dart';

/// Kâbe Tavaf (7 Şavt) ve Safa–Merve Sa'y (7 Tur) etkileşimli sayacı.
/// Köşe bazlı dualar, dairesel Kâbe ilerleme halkası ve dokunsal geri bildirim içerir.
class TavafSayEkrani extends StatefulWidget {
  final int baslangicSekme; // 0 = Tavaf, 1 = Sa'y
  const TavafSayEkrani({super.key, this.baslangicSekme = 0});

  @override
  State<TavafSayEkrani> createState() => _TavafSayEkraniState();
}

class _TavafSayEkraniState extends State<TavafSayEkrani>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  int _savt = 0; // 0..7
  int _koseIndex = 0; // 0..4
  int _toplamTavaf = 0;
  int _sayTuru = 0; // 0..7
  int _toplamSay = 0;

  static const _tavafKoseleri = [
    (
      baslik: 'HACERÜ\'L-ESVED',
      arapca: 'بِسْمِ اللَّهِ وَاللَّهُ أَكْبَرُ',
      okunus: 'Bismillâhi, Allâhu ekber',
      aciklama: 'Hacerü\'l-Esved hizasına dön, sağ elini kaldırıp istilâm ederek şavta başla.',
      aci: 0.0,
    ),
    (
      baslik: 'RÜKN-İ IRAKÎ',
      arapca: 'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ',
      okunus: 'Sübhânallâhi velhamdülillâhi ve lâ ilâhe illallâhu vallâhu ekber',
      aciklama: 'Kendi sözlerinle samimi dua ve zikirle yürüyüşüne devam et.',
      aci: 0.25,
    ),
    (
      baslik: 'HİCR-İ İSMAİL (HATÎM)',
      arapca: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ',
      okunus: 'Allâhümme innî es\'elükel-afve vel-âfiyeh',
      aciklama: 'Hicr-i İsmail\'in dışından dolaş; bu bölüm Kâbe\'ye dahildir.',
      aci: 0.50,
    ),
    (
      baslik: 'RÜKN-İ ŞÂMÎ',
      arapca: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ',
      okunus: 'Lâ havle ve lâ kuvvete illâ billâhil-aliyyil-azîm',
      aciklama: 'Dua, tesbih, istiğfar veya Kur\'an okuyarak devam et.',
      aci: 0.70,
    ),
    (
      baslik: 'RÜKN-İ YEMÂNÎ → HACERÜ\'L-ESVED',
      arapca: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      okunus: 'Rabbenâ âtinâ fid-dünyâ haseneten ve fil-âhirati haseneten ve kınâ azâben-nâr',
      aciklama: 'Rükn-i Yemânî ile Hacerü\'l-Esved arasında bu sünnet duayı oku.',
      aci: 0.88,
    ),
  ];

  static const _sayDualari = [
    (
      tur: '1. Şavt • Safa → Merve',
      arapca: 'إِنَّ الصَّفَا وَالْمَرْوَةَ مِنْ شَعَائِرِ اللَّهِ',
      aciklama: 'Safa tepesinde Kâbe\'ye dönerek tekbir ve tehlil getirip Merve\'ye doğru yürü.',
    ),
    (
      tur: '2. Şavt • Merve → Safa',
      arapca: 'رَبِّ اغْفِرْ وَارْحَمْ وَتَجَاوَزْ عَمَّا تَعْلَمُ إِنَّكَ أَنْتَ الْأَعَزُّ الْأَكْرَمُ',
      aciklama: 'Yeşil ışıklar (Mil-i Ahdareyn) arasında erkekler hafif hızlı (hervele) yürür.',
    ),
    (
      tur: '3. Şavt • Safa → Merve',
      arapca: 'اللَّهُمَّ أَصْلِحْ لِي دِينِي وَدُنْيَايَ وَآخِرَتِي',
      aciklama: 'Sakin, huşulu adımlarla dua ve zikre devam et.',
    ),
    (
      tur: '4. Şavt • Merve → Safa',
      arapca: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
      aciklama: 'Kendin, ailen ve tüm ümmet için gönülden dua et.',
    ),
    (
      tur: '5. Şavt • Safa → Merve',
      arapca: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ',
      aciklama: 'Yeşil ışık bölgesinde mağfiret ve rahmet duası oku.',
    ),
    (
      tur: '6. Şavt • Merve → Safa',
      arapca: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
      aciklama: 'Safa tepesine yaklaşırken hamd ve şükürle devam et.',
    ),
    (
      tur: '7. Şavt • Safa → Merve (Son Tur)',
      arapca: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      aciklama: 'Merve tepesinde Sa\'y tamamlanır; şükür duası edilir.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.baslangicSekme.clamp(0, 1),
    );
    _yukle();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _savt = p.getInt('tavaf_savt_v1') ?? 0;
      _toplamTavaf = p.getInt('tavaf_toplam_v1') ?? 0;
      _sayTuru = p.getInt('say_turu_v1') ?? 0;
      _toplamSay = p.getInt('say_toplam_v1') ?? 0;
    });
  }

  Future<void> _kaydet() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('tavaf_savt_v1', _savt);
    await p.setInt('tavaf_toplam_v1', _toplamTavaf);
    await p.setInt('say_turu_v1', _sayTuru);
    await p.setInt('say_toplam_v1', _toplamSay);
  }

  Future<void> _savtTamamla() async {
    HapticFeedback.heavyImpact();
    setState(() {
      if (_savt < 7) {
        _savt++;
        _koseIndex = 0;
        if (_savt == 7) {
          _toplamTavaf++;
        }
      } else {
        _savt = 0;
        _koseIndex = 0;
      }
    });
    await _kaydet();
    if (_savt == 7 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Elhamdülillah! 7 şavt (1 tam tavaf) tamamlandı. Makam-ı İbrahim\'de 2 rekât tavaf namazı kılabilirsiniz.',
          ),
        ),
      );
    }
  }

  Future<void> _sayTamamla() async {
    HapticFeedback.heavyImpact();
    setState(() {
      if (_sayTuru < 7) {
        _sayTuru++;
        if (_sayTuru == 7) _toplamSay++;
      } else {
        _sayTuru = 0;
      }
    });
    await _kaydet();
    if (_sayTuru == 7 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Elhamdülillah! Safa–Merve 7 şavt Sa\'y tamamlandı. Allah kabul eylesin.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07231C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFF6F2E7),
        title: const Text(
          'Tavaf & Sa\'y Sayacı',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Sıfırla',
            onPressed: () async {
              setState(() {
                if (_tabCtrl.index == 0) {
                  _savt = 0;
                  _koseIndex = 0;
                } else {
                  _sayTuru = 0;
                }
              });
              await _kaydet();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: HuzurTema.altinParlak,
          labelColor: HuzurTema.altinParlak,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.loop_rounded, size: 19), text: 'Tavaf (7 Şavt)'),
            Tab(icon: Icon(Icons.directions_walk_rounded, size: 19), text: 'Sa\'y (7 Tur)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _tavafSekmesi(),
          _saySekmesi(),
        ],
      ),
    );
  }

  Widget _tavafSekmesi() {
    final kose = _tavafKoseleri[_koseIndex];
    final ilerleme = (_savt / 7.0).clamp(0.0, 1.0);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // 7 Şavt nokta göstergesi
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(7, (i) {
            final tamam = i < _savt;
            final aktif = i == _savt && _savt < 7;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: aktif ? 30 : 14,
              height: 14,
              decoration: BoxDecoration(
                color: tamam
                    ? HuzurTema.altinParlak
                    : (aktif
                        ? HuzurTema.altinParlak.withValues(alpha: 0.38)
                        : Colors.white12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: tamam || aktif ? HuzurTema.altinParlak : Colors.white24,
                ),
              ),
              child: tamam
                  ? const Icon(Icons.check, size: 10, color: Color(0xFF07231C))
                  : null,
            );
          }),
        ),
        const SizedBox(height: 8),
        Text(
          _savt >= 7
              ? '7 / 7 Şavt Tamamlandı • Toplam Tavaf: $_toplamTavaf'
              : '${_savt + 1}. Şavt sürüyor • Tamamlanan Tavaf: $_toplamTavaf',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
        ),
        const SizedBox(height: 16),

        // Dairesel Kâbe & Köşe İlerleme Halkası
        Center(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _koseIndex = (_koseIndex + 1) % _tavafKoseleri.length;
              });
            },
            child: SizedBox(
              width: 256,
              height: 256,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _KabeTavafPainter(
                        savtIlerleme: ilerleme,
                        koseOrani: kose.aci,
                      ),
                    ),
                  ),
                  Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: HuzurTema.altinParlak.withValues(alpha: 0.85),
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: HuzurTema.altinParlak.withValues(alpha: 0.28),
                          blurRadius: 22,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/kabe_banner.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Köşe duaları arasında geçmek için Kâbe halkasına dokunun',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54, fontSize: 11.5),
        ),
        const SizedBox(height: 14),

        // Köşe Dua Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0E3228),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HuzurTema.altinParlak.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              Text(
                kose.baslik,
                style: const TextStyle(
                  color: HuzurTema.altinParlak,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                kose.arapca,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  height: 1.7,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                kose.okunus,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFE5D7B8),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                kose.aciklama,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Altın Ana Eylem Düğmesi
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: HuzurTema.altinParlak,
              foregroundColor: const Color(0xFF07231C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            onPressed: _savtTamamla,
            icon: Icon(_savt >= 7 ? Icons.replay_rounded : Icons.check_rounded),
            label: Text(
              _savt >= 7 ? 'Yeni Tavafa Başla' : 'Bu şavtı tamamla (${_savt + 1}/7)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _saySekmesi() {
    final idx = _sayTuru.clamp(0, 6);
    final dua = _sayDualari[idx];
    final safadanMerveye = idx % 2 == 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        // 7 Tur göstergesi
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(7, (i) {
            final tamam = i < _sayTuru;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tamam ? HuzurTema.altinParlak : Colors.white12,
                border: Border.all(
                  color: i == _sayTuru ? HuzurTema.altinParlak : Colors.white24,
                  width: 1.5,
                ),
              ),
              child: Text(
                '${i + 1}',
                style: TextStyle(
                  color: tamam ? const Color(0xFF07231C) : Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),

        // Safa <-> Merve Görsel Parkur
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0E3228),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _tepeRozet('SAFA', safadanMerveye),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Yeşil Işık (Hervele Bölgesi)',
                          style: TextStyle(
                            color: Color(0xFF34D399),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: 0.5,
                          color: Color(0xFF10B981),
                          backgroundColor: Colors.white12,
                        ),
                      ],
                    ),
                  ),
                  _tepeRozet('MERVE', !safadanMerveye),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _sayTuru >= 7
                    ? 'Sa\'y Tamamlandı (7/7) • Toplam Sa\'y: $_toplamSay'
                    : dua.tur,
                style: const TextStyle(
                  color: HuzurTema.altinParlak,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Sa'y Dua Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0E3228),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HuzurTema.altinParlak.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              Text(
                dua.arapca,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  height: 1.75,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                dua.aciklama,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        SizedBox(
          height: 54,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: HuzurTema.altinParlak,
              foregroundColor: const Color(0xFF07231C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            onPressed: _sayTamamla,
            icon: Icon(_sayTuru >= 7 ? Icons.replay_rounded : Icons.check_rounded),
            label: Text(
              _sayTuru >= 7 ? 'Yeni Sa\'y Başlat' : 'Bu turu tamamla (${_sayTuru + 1}/7)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tepeRozet(String ad, bool aktif) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: aktif ? HuzurTema.altinParlak : Colors.white10,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        ad,
        style: TextStyle(
          color: aktif ? const Color(0xFF07231C) : Colors.white70,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _KabeTavafPainter extends CustomPainter {
  final double savtIlerleme;
  final double koseOrani;
  _KabeTavafPainter({required this.savtIlerleme, required this.koseOrani});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 14;

    // Dış zümrüt zemin
    canvas.drawCircle(
      c,
      r + 8,
      Paint()..color = const Color(0xFF0E352A),
    );
    // Kılavuz çember
    canvas.drawCircle(
      c,
      r - 8,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );

    // Altın ilerleme yayı (saat yönünün tersi — gerçek tavaf yönü!)
    final sweep = -(savtIlerleme == 0 ? 0.14 : savtIlerleme) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 8),
      math.pi / 4,
      sweep,
      false,
      Paint()
        ..color = HuzurTema.altinParlak
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // Hicr-i İsmail (Hatîm) yarım yayı
    canvas.drawArc(
      Rect.fromCircle(center: Offset(c.dx - 14, c.dy - 14), radius: 34),
      math.pi * 0.85,
      math.pi * 0.8,
      false,
      Paint()
        ..color = Colors.white30
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Merkezde Kâbe-i Muazzama (hafif açılı siyah küp + altın kisve kuşağı)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.22);
    final kabe = Rect.fromCenter(center: Offset.zero, width: 64, height: 64);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kabe, const Radius.circular(6)),
      Paint()..color = const Color(0xFF101414),
    );
    canvas.drawRect(
      Rect.fromLTWH(kabe.left + 2, kabe.top + 14, kabe.width - 4, 7),
      Paint()..color = HuzurTema.altinParlak,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kabe, const Radius.circular(6)),
      Paint()
        ..color = HuzurTema.altinParlak.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();

    // Aktif köşe noktası (parlak altın nokta)
    final a = (math.pi / 4) - (koseOrani * 2 * math.pi);
    final dot = Offset(c.dx + (r - 8) * math.cos(a), c.dy + (r - 8) * math.sin(a));
    canvas.drawCircle(dot, 8, Paint()..color = HuzurTema.altinParlak);
    canvas.drawCircle(dot, 4, Paint()..color = const Color(0xFF07231C));
  }

  @override
  bool shouldRepaint(covariant _KabeTavafPainter old) =>
      old.savtIlerleme != savtIlerleme || old.koseOrani != koseOrani;
}
