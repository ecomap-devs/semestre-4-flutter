import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecomapbrasil/screens/mapa_screen.dart';
import 'package:ecomapbrasil/services/geojson_service.dart';

void main() {
  group('Cache dos alertas', () {
    // Um alerta sem geometria basta: conta na legenda, sem poligono para montar.
    final arquivo = jsonEncode({
      'type': 'FeatureCollection',
      'features': [
        {
          'type': 'Feature',
          'geometry': null,
          'properties': <String, dynamic>{},
        },
      ],
    });

    test(
      'lê o arquivo uma vez, mesmo com duas chamadas ao mesmo tempo',
      () async {
        var leituras = 0;
        final servico = GeoJsonService(
          lerArquivo: () async {
            leituras++;
            return arquivo;
          },
        );

        final primeira = servico.carregar();
        final segunda = servico.carregar();
        expect((await primeira).semGeometria, 1);
        expect((await segunda).semGeometria, 1);
        expect((await servico.carregar()).semGeometria, 1);
        expect(leituras, 1);
      },
    );

    test('se a leitura falha, a próxima chamada tenta de novo', () async {
      var leituras = 0;
      final servico = GeoJsonService(
        lerArquivo: () async {
          leituras++;
          if (leituras == 1) throw Exception('sem arquivo');
          return arquivo;
        },
      );

      await expectLater(servico.carregar(), throwsException);
      expect((await servico.carregar()).semGeometria, 1);
      expect(leituras, 2);
    });

    testWidgets('voltar ao mapa não lê o arquivo dos alertas de novo', (
      tester,
    ) async {
      var leituras = 0;
      final original = GeoJsonService.compartilhado;
      // A leitura nunca termina: o teste conta só quantas vezes ela começa.
      GeoJsonService.compartilhado = GeoJsonService(
        lerArquivo: () {
          leituras++;
          return Completer<String>().future;
        },
      );
      addTearDown(() => GeoJsonService.compartilhado = original);

      Future<void> mostrar(Widget tela) =>
          tester.pumpWidget(MaterialApp(home: Scaffold(body: tela)));

      // Como a troca de aba do AppShell: o mapa sai da árvore e volta.
      await mostrar(const MapaScreen());
      await mostrar(const SizedBox());
      expect(find.byType(MapaScreen), findsNothing);
      await mostrar(const MapaScreen());
      expect(find.text('Carregando alertas...'), findsOneWidget);
      expect(leituras, 1);
    });
  });

  // Os enderecos de todas as camadas de fundo, na ordem em que sao desenhadas.
  String fundos(WidgetTester tester) => tester
      .widgetList<TileLayer>(find.byType(TileLayer))
      .map((t) => t.urlTemplate)
      .join(' | ');

  testWidgets('o botão alterna o fundo entre mapa claro e satélite', (
    tester,
  ) async {
    // Tamanho de celular: o layout muda (sem lista lateral, legenda larga), e
    // foi no celular que o botão pareceu não funcionar.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MapaScreen())),
    );
    await tester.pump();

    expect(fundos(tester), contains('World_Light_Gray_Base'));
    expect(fundos(tester), isNot(contains('World_Imagery')));
    final camadasAntes = tester.stateList(find.byType(TileLayer)).toSet();

    await tester.tap(find.text('Satélite'));
    await tester.pump();
    expect(fundos(tester), contains('World_Imagery'));
    expect(fundos(tester), isNot(contains('Light_Gray')));
    // As camadas sao NOVAS, nao as antigas com outro endereco: recarregar no
    // lugar foi o que nao redesenhava a imagem no celular.
    final camadasDepois = tester.stateList(find.byType(TileLayer)).toSet();
    expect(camadasDepois.intersection(camadasAntes), isEmpty);

    await tester.tap(find.text('Mapa'));
    await tester.pump();
    expect(fundos(tester), contains('World_Light_Gray_Base'));
    expect(fundos(tester), isNot(contains('World_Imagery')));
  });
}
