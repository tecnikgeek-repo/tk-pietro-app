// Scheda «wouuu» come sul sito (Pietro, 06/12/2026: «le card delle mie app aprono le schede non complete, senza
// nuova copertina»): colore e icona del prodotto, video, le sei funzioni, le schermate, installazione, primi passi,
// requisiti, domande e guida PDF. I dati sono il contenuto.json che il sito usa per la sua scheda
// (wp-content/uploads/pd-schede/<slug>/, campo «wow» del catalogo). Senza quel file la scheda resta quella di prima.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:video_player/video_player.dart';

import '../tema.dart';
import 'comuni.dart';

// ───────────────────────── dati ─────────────────────────

typedef Funzione = ({String svg, String titolo, String testo});
typedef Scena = ({String img, bool telefono, String titolo, String testo});
typedef Passo = ({String titolo, String testo});
typedef Sistema = ({String os, List<Passo> passi});

class SchedaWow {
  const SchedaWow({
    required this.colore,
    this.frase = '',
    this.etichetta = '',
    this.icona = '',
    this.poster = '',
    this.video = '',
    this.durata = 0,
    this.guida = '',
    this.funzioni = const [],
    this.scene = const [],
    this.uso = const [],
    this.faq = const [],
    this.requisiti = const [],
    this.installa = const [],
  });

  final Color colore;
  final String frase, etichetta, icona, poster, video, guida;
  final double durata;
  final List<Funzione> funzioni;
  final List<Scena> scene;
  final List<Passo> uso, faq;
  final List<String> requisiti;
  final List<Sistema> installa;

  /// Colore più scuro per il fondo della testata (sfumatura come la copertina del sito).
  Color get scuro {
    final h = HSLColor.fromColor(colore);
    return h.withLightness((h.lightness * .62).clamp(0, 1)).toColor();
  }

  /// [url] = indirizzo del contenuto.json (con ?v=): gli altri file stanno nella stessa cartella, stessa versione.
  factory SchedaWow.daJson(Map<String, dynamic> j, String url) {
    final base = url.split('?').first;
    final cartella = base.substring(0, base.lastIndexOf('/') + 1);
    final v = Uri.parse(url).queryParameters['v'] ?? '';
    String file(Object? n) {
      final s = n is String ? n : '';
      return s.isEmpty ? '' : '$cartella${Uri.encodeComponent(s)}${v.isEmpty ? '' : '?v=$v'}';
    }

    String s(Object? x) => x is String ? x : (x == null ? '' : '$x');
    List<Map<String, dynamic>> l(Object? x) =>
        x is List ? x.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList() : const [];
    final video = j['video'] is Map ? (j['video'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    return SchedaWow(
      colore: _colore(s(j['colore'])),
      frase: s(j['frase']),
      etichetta: s(j['etichetta']),
      icona: file(j['icona_img']),
      poster: file(video['poster']),
      video: file(video['file']),
      durata: (video['durata'] is num) ? (video['durata'] as num).toDouble() : 0,
      guida: file(j['guida']),
      funzioni: [for (final f in l(j['funzioni'])) (svg: s(f['svg']), titolo: s(f['titolo']), testo: s(f['testo']))],
      scene: [
        for (final c in l(j['scene']))
          (img: file(c['img']), telefono: c['forma'] == 'tel', titolo: s(c['titolo']), testo: s(c['testo'])),
      ],
      uso: [for (final u in l(j['uso'])) (titolo: s(u['titolo']), testo: s(u['testo']))],
      faq: [for (final f in l(j['faq'])) (titolo: s(f['d']), testo: s(f['r']))],
      requisiti: j['requisiti'] is List ? [for (final r in j['requisiti'] as List) s(r)] : const [],
      installa: [
        for (final g in l(j['installa']))
          (os: s(g['os']), passi: [for (final p in l(g['passi'])) (titolo: s(p['titolo']), testo: s(p['testo']))]),
      ],
    );
  }

  static Color _colore(String esa) {
    final h = esa.replaceFirst('#', '');
    final n = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
    return n == null ? accento : Color(n);
  }
}

final _giaLette = <String, SchedaWow>{};

/// Solo nei test: contenuto.json da file locali invece che dalla rete.
@visibleForTesting
Future<Map<String, dynamic>?> Function(String url)? wowDiProva;

/// La scheda già scaricata (null se non ancora): serve per aprire la pagina subito col colore giusto.
SchedaWow? wowInMemoria(String url) => _giaLette[url];

/// Scarica (o prende dalla cache del telefono) il contenuto.json; null se manca o non si legge.
Future<SchedaWow?> caricaWow(String url) async {
  if (url.isEmpty) return null;
  if (_giaLette[url] case final w?) return w;
  try {
    final Map<String, dynamic>? j;
    if (wowDiProva != null) {
      j = await wowDiProva!(url);
    } else {
      final f = await DefaultCacheManager().getSingleFile(url).timeout(const Duration(seconds: 12));
      j = (jsonDecode(await f.readAsString()) as Map).cast<String, dynamic>();
    }
    if (j == null) return null;
    return _giaLette[url] = SchedaWow.daJson(j, url);
  } catch (_) {
    return null;
  }
}

// ───────────────────────── pezzi della pagina ─────────────────────────

Widget _titolo(String t) => Padding(
  padding: const EdgeInsets.only(top: 26, bottom: 12),
  child: Text(t, style: stileTitolo(21)),
);

/// Testo con i <b> del sito in grassetto (il resto dei tag tolto).
Text _testoRicco(String html, TextStyle stile) {
  final pulito = html
      .replaceAll(RegExp(r'<(?!/?b>)[^>]*>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&rarr;', '→')
      .replaceAll('&nbsp;', ' ');
  final pezzi = <TextSpan>[];
  var grassetto = false;
  for (final p in pulito.split(RegExp(r'</?b>'))) {
    if (p.isNotEmpty) {
      pezzi.add(
        TextSpan(
          text: p,
          style: grassetto ? const TextStyle(fontWeight: FontWeight.w800, color: inchiostro) : null,
        ),
      );
    }
    grassetto = !grassetto;
  }
  return Text.rich(TextSpan(style: stile, children: pezzi));
}

/// Frase sotto il nome, come sulla copertina del sito.
class FraseWow extends StatelessWidget {
  const FraseWow(this.w, {super.key});

  final SchedaWow w;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 4),
    child: Text(
      w.frase,
      style: const TextStyle(color: testoMuto, fontSize: 17, height: 1.4, fontWeight: FontWeight.w500),
    ),
  );
}

/// Copertina del video: tocco → video a tutto schermo.
class CopertinaWow extends StatelessWidget {
  const CopertinaWow(this.w, {super.key});

  final SchedaWow w;

  @override
  Widget build(BuildContext context) {
    if (w.poster.isEmpty) return const SizedBox.shrink();
    final puoi = w.video.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Premibile(
        onTap: puoi ? () => apriVideoWow(context, w) : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: w.colore.withValues(alpha: .28), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImmagineRete(w.poster),
                  if (puoi) ...[
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x000B1424), Color(0xB30B1424)],
                          stops: [.45, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: w.colore, shape: BoxShape.circle),
                            child: const Icon(Icons.play_arrow_rounded, color: bianco, size: 30),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Guarda come funziona',
                                  style: TextStyle(color: bianco, fontSize: 15.5, fontWeight: FontWeight.w800),
                                ),
                                if (w.durata > 0)
                                  Text(
                                    '${w.durata.round()} secondi · senza audio',
                                    style: const TextStyle(
                                      color: grigio300,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Cosa sa fare»: le sei funzioni con l'icona nel quadrato del colore del prodotto.
class FunzioniWow extends StatelessWidget {
  const FunzioniWow(this.w, {super.key});

  final SchedaWow w;

  @override
  Widget build(BuildContext context) {
    if (w.funzioni.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titolo('Cosa sa fare'),
        for (final f in w.funzioni)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: bianco,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [BoxShadow(color: Color(0x0C0B1424), blurRadius: 10, offset: Offset(0, 3))],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: w.colore, borderRadius: BorderRadius.circular(12)),
                  child: f.svg.isEmpty
                      ? const Icon(Icons.check_rounded, color: bianco, size: 20)
                      : SvgPicture.string(
                          f.svg,
                          colorFilter: const ColorFilter.mode(bianco, BlendMode.srcIn),
                          errorBuilder: (_, _, _) => const Icon(Icons.check_rounded, color: bianco, size: 20),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.titolo,
                        style: const TextStyle(color: inchiostro, fontSize: 15.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(f.testo, style: const TextStyle(color: testoMuto, fontSize: 13.5, height: 1.45)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// «Uno sguardo dentro»: le schermate da scorrere, tocco → a tutto schermo con lo zoom.
class GiroWow extends StatefulWidget {
  const GiroWow(this.w, {super.key});

  final SchedaWow w;

  @override
  State<GiroWow> createState() => _GiroWowState();
}

class _GiroWowState extends State<GiroWow> {
  final _pagine = PageController(viewportFraction: .88);
  int _qui = 0;

  @override
  void dispose() {
    _pagine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.w;
    if (w.scene.isEmpty) return const SizedBox.shrink();
    final tel = w.scene.first.telefono;
    final largo = MediaQuery.of(context).size.width;
    // telefono: cornice verticale; pannelli e finestre: orizzontali
    final altoImg = tel ? 380.0 : (largo - 40) * .88 * .66;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titolo('Uno sguardo dentro'),
        SizedBox(
          height: altoImg + 128,
          child: OverflowBox(
            maxWidth: largo,
            child: PageView.builder(
              controller: _pagine,
              padEnds: false,
              itemCount: w.scene.length,
              onPageChanged: (i) => setState(() => _qui = i),
              itemBuilder: (_, i) {
                final s = w.scene[i];
                return Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 20 : 6, right: 6),
                  child: Container(
                    decoration: BoxDecoration(color: bianco, borderRadius: BorderRadius.circular(20)),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => _apriGrande(context, s.img),
                          child: Container(
                            height: altoImg,
                            width: double.infinity,
                            color: w.colore.withValues(alpha: .07),
                            padding: EdgeInsets.all(tel ? 12 : 8),
                            child: ImmagineRete(s.img, fit: BoxFit.contain),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (i + 1).toString().padLeft(2, '0'),
                                style: stileTitolo(20, colore: w.colore, altezza: 1.1),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.titolo,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: stileTitolo(15.5, altezza: 1.2),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      s.testo,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: testoMuto, fontSize: 12.5, height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < w.scene.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _qui ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _qui ? w.colore : grigio300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _apriGrande(BuildContext context, String img) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xF20B1424),
      pageBuilder: (_, _, _) => _Grande(img),
      transitionsBuilder: (_, a, _, f) => FadeTransition(opacity: a, child: f),
    ),
  );
}

class _Grande extends StatelessWidget {
  const _Grande(this.img);

  final String img;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(child: ImmagineRete(img, fit: BoxFit.contain)),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 8,
          child: IconButton(
            tooltip: 'Chiudi',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: bianco, size: 28),
          ),
        ),
      ],
    ),
  );
}

/// Passi numerati (installazione e primi passi), titolo in grassetto e spiegazione.
class _PassiWow extends StatelessWidget {
  const _PassiWow(this.passi, this.colore);

  final List<Passo> passi;
  final Color colore;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < passi.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: colore, shape: BoxShape.circle),
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(color: bianco, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        passi[i].titolo,
                        style: const TextStyle(color: inchiostro, fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      _testoRicco(passi[i].testo, const TextStyle(color: testoPieno, fontSize: 14, height: 1.45)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// «Come si installa» dai passi del sito; sulle app solo il sistema del telefono che si ha in mano.
class InstallaWow extends StatelessWidget {
  const InstallaWow(this.w, {super.key});

  final SchedaWow w;

  @override
  Widget build(BuildContext context) {
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final gruppi = w.installa
        .where((g) => g.passi.isNotEmpty && !(g.os == 'iPhone' && !ios) && !(g.os == 'Android' && ios))
        .toList();
    if (gruppi.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titolo('Come si installa'),
        for (final g in gruppi)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            decoration: BoxDecoration(color: bianco, borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (gruppi.length > 1 || g.os != 'WordPress') ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: w.colore, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      g.os.toUpperCase(),
                      style: const TextStyle(
                        color: bianco,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _PassiWow(g.passi, w.colore),
              ],
            ),
          ),
      ],
    );
  }
}

/// «Le prime cose da fare».
class UsoWow extends StatelessWidget {
  const UsoWow(this.w, {super.key});

  final SchedaWow w;

  @override
  Widget build(BuildContext context) => w.uso.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_titolo('Le prime cose da fare'), _PassiWow(w.uso, w.colore)],
        );
}

/// Requisiti (frasi intere, vanno a capo), domande frequenti che si aprono e guida PDF.
class FondoWow extends StatelessWidget {
  const FondoWow(this.w, {super.key});

  final SchedaWow w;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (w.requisiti.isNotEmpty) ...[
        _titolo('Cosa serve'),
        for (final r in w.requisiti)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.check_circle_rounded, size: 18, color: w.colore),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(r, style: const TextStyle(color: testoPieno, fontSize: 14, height: 1.4)),
                ),
              ],
            ),
          ),
      ],
      if (w.faq.isNotEmpty) ...[_titolo('Domande frequenti'), for (final f in w.faq) _Domanda(f, w.colore)],
      if (w.guida.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 22),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [inchiostro, inchiostro3]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: w.colore, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.picture_as_pdf_rounded, color: bianco, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('La guida in PDF', style: stileTitolo(17, colore: bianco)),
                    const SizedBox(height: 2),
                    const Text(
                      'Tutto quello che c’è qui, da tenere o stampare.',
                      style: TextStyle(color: grigio300, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                tooltip: 'Apri la guida',
                style: IconButton.styleFrom(backgroundColor: bianco, foregroundColor: inchiostro),
                onPressed: () => apriLink(context, w.guida),
                icon: const Icon(Icons.download_rounded),
              ),
            ],
          ),
        ),
    ],
  );
}

class _Domanda extends StatefulWidget {
  const _Domanda(this.f, this.colore);

  final Passo f;
  final Color colore;

  @override
  State<_Domanda> createState() => _DomandaState();
}

class _DomandaState extends State<_Domanda> {
  bool _aperta = false;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(color: bianco, borderRadius: BorderRadius.circular(16)),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _aperta = !_aperta),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.f.titolo,
                    style: const TextStyle(color: inchiostro, fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                ),
                AnimatedRotation(
                  turns: _aperta ? .5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.expand_more_rounded, color: widget.colore),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _aperta
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        widget.f.testo,
                        style: const TextStyle(color: testoMuto, fontSize: 13.5, height: 1.5),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    ),
  );
}

// ───────────────────────── video ─────────────────────────

void apriVideoWow(BuildContext context, SchedaWow w) =>
    Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _Video(w)));

class _Video extends StatefulWidget {
  const _Video(this.w);

  final SchedaWow w;

  @override
  State<_Video> createState() => _VideoState();
}

class _VideoState extends State<_Video> {
  late final VideoPlayerController _v = VideoPlayerController.networkUrl(Uri.parse(widget.w.video));
  bool _errore = false;

  @override
  void initState() {
    super.initState();
    _v.setLooping(true);
    _v
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() {});
          _v.play();
        })
        .catchError((_) {
          if (mounted) setState(() => _errore = true);
        });
  }

  @override
  void dispose() {
    _v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: inchiostro,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: _errore
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.wifi_off_rounded, color: grigio300, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Il video non parte: controlla la connessione e riprova.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: bianco, fontSize: 15),
                          ),
                        ],
                      ),
                    )
                  : !_v.value.isInitialized
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(aspectRatio: 16 / 9, child: ImmagineRete(widget.w.poster)),
                        CircularProgressIndicator(color: widget.w.colore),
                      ],
                    )
                  : GestureDetector(
                      onTap: () => setState(() => _v.value.isPlaying ? _v.pause() : _v.play()),
                      child: AspectRatio(
                        aspectRatio: _v.value.aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            VideoPlayer(_v),
                            ValueListenableBuilder(
                              valueListenable: _v,
                              builder: (_, valore, _) => AnimatedOpacity(
                                opacity: valore.isPlaying ? 0 : 1,
                                duration: const Duration(milliseconds: 180),
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(color: widget.w.colore, shape: BoxShape.circle),
                                  child: const Icon(Icons.play_arrow_rounded, color: bianco, size: 40),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: VideoProgressIndicator(
                                _v,
                                allowScrubbing: true,
                                colors: VideoProgressColors(playedColor: widget.w.colore),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                tooltip: 'Chiudi',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: bianco, size: 28),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
