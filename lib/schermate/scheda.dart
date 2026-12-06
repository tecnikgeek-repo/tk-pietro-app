// Scheda completa di un plugin, tema, programma o app: entra girando come le card del sito. Cosa fa, cosa c'è gratis
// e cosa col Pro, Pro su richiesta con suggerimento di donazione, download per ogni sistema, codice sorgente.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dati/formati.dart';
import '../dati/modelli.dart';
import '../tema.dart';
import 'comuni.dart';
import 'contatti.dart';
import 'home.dart';
import 'inizio.dart' show LogoPlay;
import 'scheda_wow.dart';
import 'vetrina.dart';

Route<void> _gira(Widget pagina) => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 560),
  reverseTransitionDuration: const Duration(milliseconds: 380),
  pageBuilder: (_, _, _) => pagina,
  transitionsBuilder: (_, anim, _, figlio) {
    final c = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
    return AnimatedBuilder(
      animation: c,
      builder: (_, f) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0012)
          ..rotateY((1 - c.value) * math.pi / 2.6),
        child: Opacity(opacity: anim.value.clamp(0, 1), child: f),
      ),
      child: figlio,
    );
  },
);

void apriSchedaPlugin(BuildContext context, Plugin p) =>
    Navigator.of(context).push(_gira(_ConWow(p.wow, (w, attesa) => _SchedaPlugin(p, w, attesa))));
void apriSchedaProgramma(BuildContext context, Programma s) =>
    Navigator.of(context).push(_gira(_ConWow(s.wow, (w, attesa) => _SchedaProgramma(s, w, attesa))));

/// Scarica la scheda wouuu (contenuto.json del sito) e ridisegna la pagina quando arriva.
/// Se non c'è o non si legge, resta la scheda di prima.
class _ConWow extends StatefulWidget {
  const _ConWow(this.url, this.pagina);

  final String url;
  final Widget Function(SchedaWow? w, bool attesa) pagina;

  @override
  State<_ConWow> createState() => _ConWowState();
}

class _ConWowState extends State<_ConWow> {
  late SchedaWow? _w = wowInMemoria(widget.url);
  late bool _attesa = _w == null && widget.url.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_attesa) {
      caricaWow(widget.url).then((w) {
        if (!mounted) return;
        setState(() {
          _w = w;
          _attesa = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.pagina(_w, _attesa);
}

/// Porta alla scheda «Scrivimi» con argomento e inizio del messaggio già scritti.
void scrivimiDi(BuildContext context, String argomento, String messaggio) {
  bozzaContatto.value = (argomento, messaggio);
  Navigator.of(context).popUntil((r) => r.isFirst);
  schedaAttiva.value = schedaScrivimi;
}

// ───────────────────────── struttura comune ─────────────────────────

class _Pagina extends StatelessWidget {
  const _Pagina({
    required this.emoji,
    required this.nome,
    required this.scena,
    required this.pillola,
    required this.dati,
    required this.corpo,
    this.azioni = const [],
    this.icona = '',
    this.copertina = '',
    this.wow,
    this.attesa = false,
  });

  final String emoji, nome, scena, pillola, icona;

  /// Copertina della card del sito (telefono con la schermata, finestra o simbolo), sopra la scena colorata.
  final String copertina;

  /// Scheda wouuu: colore, icona e frase del prodotto. [attesa] = si sta ancora scaricando (testata neutra).
  final SchedaWow? wow;
  final bool attesa;
  final List<(String, String, bool)> dati; // valore, etichetta, vivo
  final List<Widget> corpo;
  final List<Widget> azioni;

  @override
  Widget build(BuildContext context) {
    final w = wow;
    final (c1, c2) = w != null ? (w.colore, w.scuro) : (attesa ? (inchiostro3, inchiostro) : coloriScena(scena));
    final ico = (w != null && w.icona.isNotEmpty) ? w.icona : icona;
    final cima = MediaQuery.of(context).padding.top;
    final basso = MediaQuery.of(context).padding.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: carta,
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: cima + 200,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: ClipRRect(borderRadius: BorderRadius.zero, child: ScenaAnimata(c1, c2)),
                    ),
                    // la stessa copertina della card del sito, allineata a destra (il telefono resta intero)
                    if (copertina.isNotEmpty) Positioned.fill(child: CopertinaSito(copertina)),
                    Positioned(
                      top: cima + 8,
                      left: 8,
                      child: AzioneTk(Icons.arrow_back_rounded, 'Indietro', () => Navigator.of(context).pop()),
                    ),
                    Positioned(
                      top: cima + 16,
                      left: 64,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(color: bianco, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          pillola.toUpperCase(),
                          style: TextStyle(color: c2, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .6),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      bottom: -44,
                      child: IconaFluttuante(emoji, icona: ico, lato: 96, colore: c2),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 58, 20, 24 + basso + (azioni.isEmpty ? 0 : 76)),
              sliver: SliverList.list(
                children: [
                  Text(nome, style: stileTitolo(30)),
                  if (w != null && w.frase.isNotEmpty) FraseWow(w),
                  const SizedBox(height: 16),
                  // riquadri tutti alti uguali, anche se un'etichetta va a capo
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < dati.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(child: _Dato(dati[i].$1, dati[i].$2, vivo: dati[i].$3)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...corpo,
                ],
              ),
            ),
          ],
        ),
        bottomSheet: azioni.isEmpty
            ? null
            : Container(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + basso),
                decoration: const BoxDecoration(
                  color: bianco,
                  boxShadow: [BoxShadow(color: Color(0x1A0B1424), blurRadius: 20, offset: Offset(0, -4))],
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < azioni.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: azioni[i]),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

/// Bollo nero «Disponibile su Google Play / App Store»: porta direttamente alla pagina dell'app nello store.
class _BolloStore extends StatelessWidget {
  const _BolloStore({required this.apple, required this.onTap});

  final bool apple;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Premibile(
    onTap: onTap,
    child: Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (apple) const Icon(Icons.apple, color: bianco, size: 30) else const LogoPlay(),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                apple ? 'Scarica su' : 'Disponibile su',
                style: const TextStyle(color: grigio300, fontSize: 11, fontWeight: FontWeight.w600, height: 1.1),
              ),
              Text(
                apple ? 'App Store' : 'Google Play',
                style: const TextStyle(color: bianco, fontSize: 20, fontWeight: FontWeight.w800, height: 1.15),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato(this.valore, this.etichetta, {this.vivo = false});

  final String valore, etichetta;
  final bool vivo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: bianco,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [BoxShadow(color: Color(0x0C0B1424), blurRadius: 10, offset: Offset(0, 3))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            if (vivo) const PuntinoVivo(lato: 6),
            Flexible(
              child: Text(
                valore,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: inchiostro, fontSize: 15.5, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          etichetta,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: grigio500, fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

Widget _sezione(String titolo) => Padding(
  padding: const EdgeInsets.only(top: 22, bottom: 10),
  child: Text(titolo, style: stileTitolo(21)),
);

Widget _paragrafo(String t) => Text(
  t,
  style: const TextStyle(color: testoPieno, fontSize: 15.5, height: 1.55, fontWeight: FontWeight.w400),
);

class _Elenco extends StatelessWidget {
  const _Elenco(this.voci, {required this.icona, required this.colore, this.titolo, this.fondo = bianco});

  final List<String> voci;
  final IconData icona;
  final Color colore, fondo;
  final String? titolo;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titolo != null) ...[TitoloSezione(titolo!, colore: colore), const SizedBox(height: 8)],
        for (final v in voci)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 1),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(color: colore.withValues(alpha: .14), shape: BoxShape.circle),
                  child: Icon(icona, size: 13, color: colore),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    v,
                    style: const TextStyle(color: testoPieno, fontSize: 14, height: 1.4, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

// ───────────────────────── plugin e temi ─────────────────────────

class _SchedaPlugin extends StatelessWidget {
  const _SchedaPlugin(this.p, this.w, this.attesa);

  final Plugin p;
  final SchedaWow? w;
  final bool attesa;

  @override
  Widget build(BuildContext context) {
    final cosa = p.tema ? 'tema' : 'plugin';
    final soloPro = p.tipo == 'solo-pro';
    return _Pagina(
      emoji: p.emoji,
      icona: p.icona,
      nome: p.nome,
      scena: p.scena,
      pillola: etichettaTipo(p.tipo),
      copertina: p.copertina,
      wow: w,
      attesa: attesa,
      dati: [
        if (p.installazioni > 0) (numero(p.installazioni), 'installazioni attive', true),
        if (p.versione.isNotEmpty) ('v${p.versione}', 'versione', false),
        if (p.categoria.isNotEmpty && !p.tema) (p.categoria, 'categoria', false),
        if (p.tema) ('WordPress', 'tema', false),
      ].take(3).toList(),
      corpo: [
        if (w != null) CopertinaWow(w!),
        _sezione('Cosa fa'),
        _paragrafo(p.desc.isNotEmpty ? p.desc : p.corta),
        if (w != null) ...[FunzioniWow(w!), GiroWow(w!), const SizedBox(height: 8)],
        if (p.free.isNotEmpty)
          _Elenco(
            p.free,
            titolo: soloPro ? 'Cosa fa' : 'Gratis, per sempre',
            icona: Icons.check_rounded,
            colore: const Color(0xFF16A34A),
          ),
        if (p.pro.isNotEmpty)
          _Elenco(p.pro, titolo: 'Con il Pro', icona: Icons.star_rounded, colore: accentoScuro, fondo: cielo),
        if (p.sblocca.isNotEmpty && (soloPro || p.pro.isEmpty)) ...[const SizedBox(height: 12), _paragrafo(p.sblocca)],
        if (!soloPro && p.pro.isNotEmpty) _ProSuRichiesta(p),
        if (soloPro) ...[
          _sezione('Ti interessa?'),
          _paragrafo('Questo $cosa lo preparo su misura: scrivimi cosa ti serve e ti spiego come lavorarci insieme.'),
        ],
        if (w != null && w!.installa.isNotEmpty)
          InstallaWow(w!)
        else ...[
          _sezione('Come si installa'),
          _Passi([
            'Scarica lo ZIP qui sotto.',
            p.tema
                ? 'Nel tuo WordPress vai su Aspetto → Temi → Aggiungi nuovo → Carica tema.'
                : 'Nel tuo WordPress vai su Plugin → Aggiungi nuovo → Carica plugin.',
            'Scegli il file, installa e attiva: lo trovi nel menu a sinistra.',
          ]),
        ],
        if (w != null) ...[UsoWow(w!), FondoWow(w!)],
      ],
      azioni: [
        if (p.scarica.isNotEmpty)
          BottoneTk(testo: 'Scarica gratis', icona: Icons.download_rounded, onTap: () => apriLink(context, p.scarica))
        else
          BottoneTk(
            testo: 'Contattami',
            icona: Icons.mail_rounded,
            onTap: () =>
                scrivimiDi(context, 'Un plugin o il suo Pro', 'Ciao Pietro, mi interessa ${p.nome} per il mio sito: '),
          ),
        if (p.scheda.isNotEmpty)
          BottoneTk(
            testo: 'Sul sito',
            icona: Icons.open_in_new_rounded,
            chiaro: true,
            onTap: () => apriLink(context, p.scheda),
          ),
      ],
    );
  }
}

class _Passi extends StatelessWidget {
  const _Passi(this.passi);

  final List<String> passi;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < passi.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: inchiostro, shape: BoxShape.circle),
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(color: sole, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(passi[i], style: const TextStyle(color: testoPieno, fontSize: 14.5, height: 1.4)),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Contributo per il Pro: Annuale o Lifetime, poi la finestra con la nota da incollare su PayPal.
/// Pro su richiesta (Pietro, 2026-10-11) con suggerimento di donazione (2026-11-07): mai un listino.
class _ProSuRichiesta extends StatelessWidget {
  const _ProSuRichiesta(this.p);

  final Plugin p;

  static Widget _riga(String cosa, String quanto) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(cosa, style: const TextStyle(color: grigio300, fontSize: 13.5)),
        ),
        Text(quanto, style: stileTitolo(17, colore: bianco)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final idea = p.contributo;
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [inchiostro, inchiostro3],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'VERSIONE PRO',
            style: TextStyle(color: grigio300, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2),
          ),
          const SizedBox(height: 6),
          Text('Su richiesta', style: stileTitolo(21, colore: bianco)),
          const SizedBox(height: 4),
          const Text(
            'Scrivimi e ne parliamo: ti spiego cosa sblocca sul tuo sito.',
            style: TextStyle(color: grigio300, fontSize: 13),
          ),
          if (idea != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: bianco.withValues(alpha: .07),
                border: Border.all(color: bianco.withValues(alpha: .14)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Non sai quanto donare? Un’idea:',
                    style: TextStyle(color: bianco, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _riga('Per 1 anno', '${idea.$1} €'),
                  _riga('Lifetime, per sempre', '${idea.$2} €'),
                  const SizedBox(height: 6),
                  const Text(
                    'È solo un suggerimento: scrivimi e ne parliamo.',
                    style: TextStyle(color: grigio300, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          BottoneTk(
            testo: 'Contattami per il Pro',
            icona: Icons.mail_rounded,
            onTap: () => scrivimiDi(
              context,
              'Un plugin o il suo Pro',
              'Ciao Pietro, mi interessa la versione Pro di ${p.nome} per il mio sito: ',
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── programmi e app ─────────────────────────

class _SchedaProgramma extends StatelessWidget {
  const _SchedaProgramma(this.s, this.w, this.attesa);

  final Programma s;
  final SchedaWow? w;
  final bool attesa;

  @override
  Widget build(BuildContext context) {
    final d = s.scarica;
    final android = defaultTargetPlatform == TargetPlatform.android;
    final iphone = defaultTargetPlatform == TargetPlatform.iOS;
    final azioni = <Widget>[
      // app: il bollo dello store del telefono, che apre direttamente la pagina dell'app
      if (android && s.play.isNotEmpty)
        _BolloStore(apple: false, onTap: () => apriLink(context, s.play))
      else if (iphone && s.ios.isNotEmpty)
        _BolloStore(apple: true, onTap: () => apriLink(context, s.ios))
      else if (d['android'] != null && android)
        BottoneTk(
          testo: 'Scarica per Android',
          icona: Icons.android_rounded,
          onTap: () => apriLink(context, d['android']!),
        ),
      if (d['windows'] != null)
        BottoneTk(testo: 'Windows', icona: Icons.window_rounded, onTap: () => apriLink(context, d['windows']!)),
      if (d['mac'] != null)
        BottoneTk(testo: 'Mac', icona: Icons.laptop_mac_rounded, onTap: () => apriLink(context, d['mac']!)),
      if (d['link'] != null)
        BottoneTk(testo: 'Scarica', icona: Icons.download_rounded, onTap: () => apriLink(context, d['link']!)),
      if (d.isEmpty ||
          (s.gruppo != 'software' &&
              d['link'] == null &&
              !(android && (s.play.isNotEmpty || d['android'] != null)) &&
              !(iphone && s.ios.isNotEmpty)))
        BottoneTk(
          testo: 'Contattami',
          icona: Icons.mail_rounded,
          onTap: () => scrivimiDi(context, 'Un’app', 'Ciao Pietro, mi interessa ${s.nome}: '),
        ),
    ];
    return _Pagina(
      emoji: s.emoji,
      icona: s.icona,
      nome: s.nome,
      scena: s.gruppo,
      pillola: s.codice.isNotEmpty ? 'Gratis · software libero' : etichettaTipo(s.gruppo),
      copertina: s.copertina,
      wow: w,
      attesa: attesa,
      dati: [
        if (s.installazioni > 0) (numero(s.installazioni), 'installazioni attive', true),
        if (s.versione.isNotEmpty) ('v${s.versione}', 'versione', false),
        (s.disponibili.join(' · '), s.inArrivo.isEmpty ? 'funziona su' : '${s.inArrivo.join(', ')} presto', false),
      ].take(3).toList(),
      corpo: [
        if (w != null) CopertinaWow(w!),
        _sezione('Cosa fa'),
        _paragrafo(s.cosa.isNotEmpty ? s.cosa : s.corta),
        if (w != null) ...[
          FunzioniWow(w!),
          GiroWow(w!),
        ] else if (s.punti.isNotEmpty)
          _Elenco(s.punti, titolo: 'In breve', icona: Icons.check_rounded, colore: coloriScena(s.gruppo).$2),
        if (d['macIntel'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton.icon(
              onPressed: () => apriLink(context, d['macIntel']!),
              icon: const Icon(Icons.memory_rounded, size: 18),
              label: const Text('Hai un Mac con processore Intel? Scarica questa versione'),
            ),
          ),
        if (d['linux'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton.icon(
              onPressed: () => apriLink(context, d['linux']!),
              icon: const Icon(Icons.terminal_rounded, size: 18),
              label: const Text('Usi Linux? Scarica la versione per Linux'),
            ),
          ),
        if (s.codice.isNotEmpty) ...[
          _sezione('Software libero'),
          _paragrafo(
            'Tutte le funzioni sono gratis, senza chiavi né pubblicità. Il codice è pubblico (licenza AGPL-3.0): '
            'chiunque può controllarlo.',
          ),
          const SizedBox(height: 10),
          BottoneTk(
            testo: 'Codice su GitHub',
            icona: Icons.code_rounded,
            chiaro: true,
            onTap: () => apriLink(context, s.codice),
          ),
        ],
        if (w != null) ...[InstallaWow(w!), UsoWow(w!), FondoWow(w!)],
      ],
      // al massimo due pulsanti in fondo: Windows e Mac, oppure Android
      azioni: azioni.take(2).toList(),
    );
  }
}
