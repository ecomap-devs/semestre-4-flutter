// O app de verdade, com Firebase e Supabase, passando pelas quatro abas. Roda no
// simulador do iPhone, pela CI (.github/workflows/ios.yml): ninguém do grupo tem Mac,
// e é aqui que o iOS é testado. Também roda num Android ligado ao computador:
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/app_test.dart --dart-define-from-file=env.json
//
// Os prints saem em capturas/. Só lê dados: não entra em conta nem grava nada.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:ecomapbrasil/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Espera, em tempo real, até [alvo] aparecer. O `pumpAndSettle` não serve:
  /// a abertura da Início troca de foto sozinha e nunca fica parada.
  Future<void> esperar(
    WidgetTester tester,
    Finder alvo, {
    Duration limite = const Duration(seconds: 60),
  }) async {
    final fim = DateTime.now().add(limite);
    while (DateTime.now().isBefore(fim)) {
      await tester.pump(const Duration(milliseconds: 250));
      if (alvo.evaluate().isNotEmpty) return;
    }
    fail('Não apareceu em ${limite.inSeconds} s: $alvo');
  }

  /// Espera [alvo] sumir.
  Future<void> esperarSumir(
    WidgetTester tester,
    Finder alvo, {
    Duration limite = const Duration(seconds: 60),
  }) async {
    final fim = DateTime.now().add(limite);
    while (DateTime.now().isBefore(fim)) {
      await tester.pump(const Duration(milliseconds: 250));
      if (alvo.evaluate().isEmpty) return;
    }
    fail('Não sumiu em ${limite.inSeconds} s: $alvo');
  }

  Finder aba(String rotulo) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(rotulo),
  );

  Future<void> abrirAba(WidgetTester tester, String rotulo) async {
    await tester.tap(aba(rotulo));
    // A troca de aba anima por 550 ms.
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> capturar(WidgetTester tester, String nome) async {
    // Deixa as fotos da rede chegarem antes do print.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await binding.takeScreenshot(nome);
  }

  testWidgets('o app abre e as quatro abas funcionam', (tester) async {
    await app.main();
    // No Android, o print só sai depois de trocar a superfície por imagem; no
    // iPhone não precisa.
    if (defaultTargetPlatform == TargetPlatform.android) {
      await binding.convertFlutterSurfaceToImage();
    }

    // Sem credenciais o app abre na tela que lista o que falta: o teste para aqui.
    await esperar(tester, find.byType(NavigationBar));

    // Início: as avaliações vêm do Firestore. Terminar de carregar sem o aviso
    // de falha prova que o Firebase subiu no aparelho.
    await esperarSumir(tester, find.text('Carregando avaliações...'));
    expect(
      find.text('Não foi possível carregar as avaliações agora.'),
      findsNothing,
    );
    await capturar(tester, '1-inicio');

    // Mapa: os 15 MB de alertas lidos e parseados no aparelho.
    await abrirAba(tester, 'Mapa');
    await esperar(tester, find.textContaining(' alertas · '));
    expect(find.text('Não foi possível carregar os alertas'), findsNothing);
    await capturar(tester, '2-mapa');

    // Animais: o catálogo, com as fotos do Wikimedia Commons.
    await abrirAba(tester, 'Animais');
    await esperar(tester, find.text('Onça-pintada'));
    await capturar(tester, '3-animais');

    // Fotos: sem conta, a aba pede para entrar.
    await abrirAba(tester, 'Fotos');
    await esperar(tester, find.widgetWithText(FilledButton, 'Entrar'));
    await capturar(tester, '4-fotos');
  });
}
