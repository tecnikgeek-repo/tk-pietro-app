// Anteprime della scheda wouuu con i contenuti veri (Dropbox/CLAUDE/dev/schede-wow/out): build/anteprime/wow-*.png.
// Senza quella cartella (repo pubblico, GitHub) il test non fa niente.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tkpietro/dati/modelli.dart';
import 'package:tkpietro/schermate/comuni.dart';
import 'package:tkpietro/schermate/scheda.dart';
import 'package:tkpietro/schermate/scheda_wow.dart';
import 'package:tkpietro/tema.dart';

import 'caratteri.dart';

const _out = 'C:/Users/box/Dropbox/CLAUDE/dev/schede-wow/out';
const _sito = 'https://pietrodefilippis.it/wp-content/uploads/pd-schede';

String _locale(String url) {
  final pezzi = url.split('?').first.split('/');
  return '$_out/${pezzi[pezzi.length - 2]}/${Uri.decodeComponent(pezzi.last)}';
}

Future<void> _carattere(String famiglia, List<String> file) async {
  final l = FontLoader(famiglia);
  for (final f in file) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

Future<void> _scatta(WidgetTester t, void Function(BuildContext) apri, String nome, double giu) async {
  final k = GlobalKey();
  await t.pumpWidget(
    RepaintBoundary(
      key: k,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: temaKit().copyWith(scaffoldBackgroundColor: carta),
        locale: const Locale('it'),
        supportedLocales: const [Locale('it')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) {
            WidgetsBinding.instance.addPostFrameCallback((_) => apri(context));
            return const Scaffold();
          },
        ),
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 500));
  }
  if (giu > 0) {
    // la pagina verticale della scheda (il trascinamento si fermava sul carosello delle schermate)
    final pos = t
        .state<ScrollableState>(
          find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last,
        )
        .position;
    // la lista sa quanto è lunga solo man mano che disegna: si scende a più riprese
    for (var i = 0; i < 12 && pos.pixels < giu && pos.pixels < pos.maxScrollExtent; i++) {
      pos.jumpTo(giu.clamp(0, pos.maxScrollExtent));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pump(const Duration(milliseconds: 600));
  }
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pump(const Duration(milliseconds: 500));
  }
  await t.runAsync(() async {
    final img = await (k.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/anteprime').createSync(recursive: true);
    File('build/anteprime/$nome.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  final presenti = Directory(_out).existsSync();

  setUpAll(() async {
    if (!presenti) return;
    await caricaCaratteri();
    await _carattere('Fraunces', ['assets/font/Fraunces-SemiBold.ttf', 'assets/font/Fraunces-ExtraBold.ttf']);
    configTk = configPietro;
    wowDiProva = (url) async => (jsonDecode(File(_locale(url)).readAsStringSync()) as Map).cast<String, dynamic>();
    immaginiDiProva = (url) {
      final f = File(_locale(url));
      return f.existsSync() ? FileImage(f) : const AssetImage('assets/img/pietro.jpg');
    };
  });

  testWidgets('scheda wouuu', (t) async {
    if (!presenti) return;
    t.view.physicalSize = const Size(824, 1830);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);

    const app = Programma(
      slug: 'tk-pdf-app',
      nome: 'tk-pdf',
      gruppo: 'app',
      cosa: 'La versione per telefono del programma per computer: apri i PDF e li annoti col dito.',
      piattaforme: ['Android', 'iPhone'],
      installazioni: 4,
      codice: 'https://github.com/tecnikgeek-repo/tk-pdf-app',
      scarica: {'android': 'https://pietrodefilippis.it/scarica-app/tk-pdf-app/'},
      wow: '$_sito/tk-pdf-app/contenuto.json?v=1',
    );
    const plugin = Plugin(
      slug: 'tk-condomini',
      nome: 'tk-condomini',
      tipo: 'solo-pro',
      desc: 'Gestione dei condomini con un pannello per l’amministratore e un’area riservata sul sito.',
      versione: '2.7.13',
      categoria: 'Gestionale',
      wow: '$_sito/tk-condomini/contenuto.json?v=1',
    );
    const programma = Programma(
      slug: 'tk-pdf',
      nome: 'tk-pdf',
      gruppo: 'software',
      cosa: 'Un programma per Windows, Mac e Linux per lavorare con i PDF senza abbonamenti.',
      piattaforme: ['Windows', 'macOS', 'Linux'],
      codice: 'https://github.com/tecnikgeek-repo/tk-pdf',
      scarica: {'windows': 'x', 'mac': 'y'},
      wow: '$_sito/tk-pdf/contenuto.json?v=1',
    );
    for (final giu in <double>[0, 800, 1700, 2600, 3500, 4400]) {
      await _scatta(t, (c) => apriSchedaProgramma(c, app), 'wow-app-${giu.round()}', giu);
    }
    for (final giu in <double>[0, 900, 1900, 2900]) {
      await _scatta(t, (c) => apriSchedaPlugin(c, plugin), 'wow-plugin-${giu.round()}', giu);
    }
    for (final giu in <double>[0, 1700]) {
      await _scatta(t, (c) => apriSchedaProgramma(c, programma), 'wow-programma-${giu.round()}', giu);
    }
  });
}
