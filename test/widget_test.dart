import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:ecomapbrasil/config/env.dart';
import 'package:ecomapbrasil/data/animais_data.dart';
import 'package:ecomapbrasil/data/biomas_data.dart';
import 'package:ecomapbrasil/data/especies_data.dart';
import 'package:ecomapbrasil/main.dart';
import 'package:ecomapbrasil/models/animal.dart';
import 'package:ecomapbrasil/models/avaliacao.dart';
import 'package:ecomapbrasil/models/bioma.dart';
import 'package:ecomapbrasil/services/geojson_service.dart';
import 'package:ecomapbrasil/theme/app_theme.dart';
import 'package:ecomapbrasil/widgets/estrelas.dart';

void main() {
  group('Animal', () {
    test('status vem da lista nacional e da IUCN, não escrito à mão', () {
      Animal chamado(String nome) => animais.firstWhere((a) => a.nome == nome);
      // A onça é vulnerável no Brasil e quase ameaçada no mundo; até
      // 28/10/2026 aparecia como "criticamente ameaçada".
      expect(chamado('Onça-pintada').status, 'Vulnerável');
      expect(chamado('Onça-pintada').iucn, 'Quase ameaçada');
      // Reintroduzida em 2022: CR aqui, ainda EW na IUCN.
      expect(chamado('Ararinha-azul').status, 'Criticamente em perigo');
      expect(chamado('Ararinha-azul').iucn, 'Extinta na natureza');
    });

    test('toda espécie do catálogo tem status gerado', () {
      expect(animais, hasLength(45));
      for (final a in animais) {
        final status = statusEspecies[a.cientifico];
        expect(status, isNotNull, reason: a.nome);
        // Fora da lista nacional, e só aí, aparece como não ameaçada.
        expect(a.ehAmeacada, status!.nacional != null, reason: a.nome);
        expect(AppCores.status.containsKey(a.status), isTrue, reason: a.nome);
      }
      expect(animais.where((a) => a.ehAmeacada), hasLength(27));
    });

    test('fora da lista nacional é "Não ameaçada", com a cor da mata', () {
      final capivara = animais.firstWhere((a) => a.nome == 'Capivara');
      expect(capivara.status, naoAmeacada);
      expect(capivara.iucn, 'Menos preocupante');
      expect(capivara.corStatus, AppCores.mata);
    });

    // Ate 10/11/2026 as sete primeiras fotos eram do bucket `animals`, sem
    // origem registrada (copia de sites de terceiros). Agora toda foto e do
    // Wikimedia Commons, com autor, licenca e link.
    test('toda foto é do Wikimedia Commons, com autor, licença e link', () {
      for (final a in animais) {
        expect(a.imagem, isNot(contains('.supabase.co/')), reason: a.nome);
        expect(
          Uri.parse(a.imagem).host,
          anyOf('thumb.wikimedia.org', 'upload.wikimedia.org'),
          reason: a.nome,
        );
        final c = a.credito;
        expect(c, isNotNull, reason: a.nome);
        if (c == null) continue;
        expect(c.autor, isNotEmpty, reason: a.nome);
        expect(c.licenca, isNotEmpty, reason: a.nome);
        expect(
          c.link,
          startsWith('https://commons.wikimedia.org/wiki/File:'),
          reason: a.nome,
        );
      }
    });

    test('saíram as espécies sem fonte ou com foto trocada', () {
      final nomes = animais.map((a) => a.nome);
      expect(nomes, isNot(contains('Tucano-de-bico-preto')));
      expect(nomes, isNot(contains('Perereca-verde-da-mata')));
      expect(nomes, isNot(contains('Arara-azul')));
      expect(nomes, contains('Arara-azul-de-lear'));
    });

    test('população só aparece com fonte e link', () {
      final comPopulacao = animais.where((a) => a.populacao != null);
      expect(comPopulacao.map((a) => a.nome), [
        'Onça-pintada',
        'Arara-azul-de-lear',
        'Mico-leão-dourado',
      ]);
      for (final a in comPopulacao) {
        expect(a.populacao!.fonte, isNotEmpty, reason: a.nome);
        expect(a.populacao!.link, startsWith('https://'), reason: a.nome);
      }
    });

    test('IUCN não avaliada vira texto, não "null"', () {
      const a = Animal(
        nome: 'Teste',
        cientifico: 'Testus testus',
        status: 'Em perigo',
        iucn: null,
        bioma: 'Cerrado',
        regiao: 'Centro-Oeste',
        descricao: '',
        imagem: '',
        ameacas: [],
      );
      expect(a.iucnOuNaoAvaliada, 'não avaliada');
      expect(a.corStatus, AppCores.ocreTexto);
    });

    test('filtros só listam bioma e status que têm espécie', () {
      expect(biomasFiltro, [
        'Todos',
        'Amazônia',
        'Cerrado',
        'Mata Atlântica',
        'Caatinga',
        'Pantanal',
        'Pampa',
      ]);
      for (final b in biomasFiltro.skip(1)) {
        expect(animais.any((a) => a.bioma == b), isTrue, reason: b);
      }
      // Do mais grave ao menos grave.
      expect(statusFiltro, [
        'Todos',
        soAmeacadas,
        'Criticamente em perigo',
        'Em perigo',
        'Vulnerável',
        'Não ameaçada',
      ]);
    });

    test('"Só ameaçadas" junta as categorias da lista nacional', () {
      final so = animais.where((a) => passaNoFiltroStatus(a, soAmeacadas));
      expect(so.every((a) => a.ehAmeacada), isTrue);
      expect(so, hasLength(27));
      expect(animais.where((a) => passaNoFiltroStatus(a, 'Todos')), animais);
      expect(
        animais
            .where((a) => passaNoFiltroStatus(a, 'Em perigo'))
            .map((a) => a.status)
            .toSet(),
        {'Em perigo'},
      );
    });
  });

  group('Bioma', () {
    test('os seis biomas estão presentes', () {
      expect(biomas, hasLength(6));
      expect(
        biomas.map((b) => b.nome),
        containsAll(<String>[
          'Amazônia',
          'Cerrado',
          'Caatinga',
          'Mata Atlântica',
          'Pantanal',
          'Pampa',
        ]),
      );
    });

    test('todo bioma tem ao menos uma parte', () {
      for (final b in biomas) {
        expect(b.poligonos, isNotEmpty, reason: b.nome);
      }
    });

    test(
      'todo anel, contorno ou buraco, é fechado e tem ao menos 3 pontos',
      () {
        for (final b in biomas) {
          for (final anel in [...b.poligonos, ...b.buracos]) {
            expect(anel.length, greaterThanOrEqualTo(3), reason: b.nome);
            expect(anel.first, anel.last, reason: '${b.nome}: anel não fecha');
          }
        }
      },
    );

    test('centro cai dentro do território brasileiro', () {
      for (final b in biomas) {
        expect(b.centro.latitude, inInclusiveRange(-34, 6), reason: b.nome);
        expect(b.centro.longitude, inInclusiveRange(-74, -34), reason: b.nome);
      }
    });

    test('limites envolvem todas as partes do bioma', () {
      for (final b in biomas) {
        for (final anel in b.poligonos) {
          for (final p in anel) {
            expect(b.limites.contains(p), isTrue, reason: b.nome);
          }
        }
      }
    });

    test('preposição concorda com o nome do bioma', () {
      String de(String nome) =>
          biomas.firstWhere((b) => b.nome == nome).preposicao;
      expect(de('Amazônia'), 'da');
      expect(de('Cerrado'), 'do');
      expect(de('Pampa'), 'do');
      expect(de('Mata Atlântica'), 'da');
    });

    test('área grande sai em milhões, área menor em milhares', () {
      final amazonia = biomas.firstWhere((b) => b.nome == 'Amazônia');
      final pantanal = biomas.firstWhere((b) => b.nome == 'Pantanal');
      expect(amazonia.areaFormatada, contains('mi km²'));
      expect(pantanal.areaFormatada, contains('mil km²'));
    });

    // Com o limite do IBGE, cada cidade abaixo cai em um bioma só. Com os
    // retângulos antigos, São Paulo caía no Cerrado e na Mata Atlântica.
    const cidades = {
      // Manaus fica na margem do rio, que o IBGE separa como massa d'água;
      // por isso o ponto da Amazônia é no interior, longe da calha.
      'Interior do Amazonas': (LatLng(-6.00, -60.00), 'Amazônia'),
      'Brasília': (LatLng(-15.79, -47.88), 'Cerrado'),
      'Salgueiro (PE)': (LatLng(-8.07, -39.12), 'Caatinga'),
      'São Paulo': (LatLng(-23.55, -46.63), 'Mata Atlântica'),
      'Nhecolândia (MS)': (LatLng(-18.90, -56.60), 'Pantanal'),
      'Bagé (RS)': (LatLng(-31.33, -54.10), 'Pampa'),
    };

    test('contem: cada cidade cai no seu bioma, e só nele', () {
      for (final MapEntry(key: cidade, value: (ponto, esperado))
          in cidades.entries) {
        final donos = biomas.where((b) => b.contem(ponto)).map((b) => b.nome);
        expect(donos, [esperado], reason: cidade);
      }
    });

    test('maisEspecificoEm: cada cidade devolve o seu bioma', () {
      for (final MapEntry(key: cidade, value: (ponto, esperado))
          in cidades.entries) {
        expect(
          Bioma.maisEspecificoEm(biomas, ponto)?.nome,
          esperado,
          reason: cidade,
        );
      }
    });

    test('contem: ponto no Atlântico não cai em bioma nenhum', () {
      const altoMar = LatLng(-20, -25);
      for (final b in biomas) {
        expect(b.contem(altoMar), isFalse, reason: b.nome);
      }
    });

    test('maisEspecificoEm: ponto no Atlântico não devolve bioma', () {
      expect(Bioma.maisEspecificoEm(biomas, const LatLng(-20, -25)), isNull);
    });

    test('contem: a Amazônia não engole um ponto do Sul', () {
      final amazonia = biomas.firstWhere((b) => b.nome == 'Amazônia');
      // Porto Alegre.
      expect(amazonia.contem(const LatLng(-30.03, -51.23)), isFalse);
    });

    // O IBGE tira as massas d'água dos biomas, e a represa de Balbina vira um
    // buraco na Amazônia. Ponto no buraco não é do bioma, nem para `contem`
    // nem para `maisEspecificoEm`.
    test('buraco: ponto no buraco não pertence ao bioma que o cerca', () {
      const externo = [
        LatLng(0, 0),
        LatLng(0, 10),
        LatLng(-10, 10),
        LatLng(-10, 0),
        LatLng(0, 0),
      ];
      const buraco = [
        LatLng(-4, 4),
        LatLng(-4, 6),
        LatLng(-6, 6),
        LatLng(-6, 4),
        LatLng(-4, 4),
      ];
      const b = Bioma(
        nome: 'Teste',
        areaKm2: 1,
        percentualDesmatado: 0,
        descricao: '',
        poligonos: [externo],
        buracos: [buraco],
      );
      expect(b.contem(const LatLng(-5, 5)), isFalse);
      expect(b.contem(const LatLng(-2, 2)), isTrue);
      expect(Bioma.maisEspecificoEm([b], const LatLng(-5, 5)), isNull);
      expect(b.buracosDe(externo), [buraco]);
      expect(b.buracosDe(buraco), isEmpty);
    });

    test("a Amazônia traz a massa d'água do IBGE como buraco", () {
      final amazonia = biomas.firstWhere((b) => b.nome == 'Amazônia');
      expect(amazonia.buracos, isNotEmpty);
      // E o desenho acha o contorno de cada buraco.
      final ligados = [
        for (final c in amazonia.poligonos) ...amazonia.buracosDe(c),
      ];
      expect(ligados, hasLength(amazonia.buracos.length));
    });
  });
  group('AlertaDesmatamento.doGeoJson', () {
    Map<String, dynamic> featureValida() => {
      'type': 'Feature',
      'geometry': {
        'type': 'Polygon',
        'coordinates': [
          [
            [-52.4897, -6.71017],
            [-52.49377, -6.71026],
            [-52.48901, -6.71604],
            [-52.4897, -6.71017],
          ],
        ],
      },
      // Os campos do arquivo que o scripts/deter/gerar.py do site gera.
      'properties': {
        'classname': 'desmatamento',
        'view_date': '2026-10-16',
        'areaha': 71.6,
        'municipality': 'São Félix do Xingu',
        'uf': 'PA',
        'bioma': 'Amazônia Legal',
      },
    };

    test('lê uma feature bem formada e inverte lng/lat para LatLng', () {
      final a = AlertaDesmatamento.doGeoJson(featureValida());
      expect(a, isNotNull);
      expect(a!.bioma, 'Amazônia Legal');
      expect(a.estado, 'PA');
      expect(a.municipio, 'São Félix do Xingu');
      expect(a.areaHa, 71.6);
      expect(a.data, '2026-10-16');
      expect(a.classe, 'desmatamento');
      expect(a.partes, hasLength(1));
      // No GeoJSON a ordem é [lng, lat]; no LatLng é (lat, lng).
      expect(
        a.partes.first.contorno.first.latitude,
        closeTo(-6.71017, 0.00001),
      );
      expect(
        a.partes.first.contorno.first.longitude,
        closeTo(-52.4897, 0.00001),
      );
    });

    test('lê MultiPolygon e guarda uma parte por pedaço', () {
      // Regressão: até 09/09 este caso devolvia null e o mapa perdia 1.756
      // alertas — 25,4% da área desmatada do arquivo.
      final f = featureValida();
      f['geometry'] = {
        'type': 'MultiPolygon',
        'coordinates': [
          [
            [
              [-52.0, -6.0],
              [-52.1, -6.0],
              [-52.1, -6.1],
              [-52.0, -6.0],
            ],
          ],
          [
            [
              [-53.0, -7.0],
              [-53.1, -7.0],
              [-53.1, -7.1],
              [-53.0, -7.0],
            ],
          ],
        ],
      };
      final a = AlertaDesmatamento.doGeoJson(f);
      expect(a, isNotNull);
      expect(a!.partes, hasLength(2));
      expect(a.partes[1].contorno.first.longitude, closeTo(-53.0, 0.00001));
      // As propriedades continuam sendo as do alerta, não de cada pedaço.
      expect(a.areaHa, 71.6);
    });

    test('parte degenerada não derruba as outras do mesmo alerta', () {
      final f = featureValida();
      f['geometry'] = {
        'type': 'MultiPolygon',
        'coordinates': [
          [
            [
              [-52.0, -6.0],
              [-52.1, -6.1],
            ],
          ],
          [
            [
              [-53.0, -7.0],
              [-53.1, -7.0],
              [-53.1, -7.1],
              [-53.0, -7.0],
            ],
          ],
        ],
      };
      final a = AlertaDesmatamento.doGeoJson(f);
      expect(a, isNotNull);
      expect(a!.partes, hasLength(1));
    });

    test('devolve null para geometria que não é área', () {
      final f = featureValida();
      f['geometry'] = {
        'type': 'Point',
        'coordinates': <double>[-52.0, -6.0],
      };
      expect(AlertaDesmatamento.doGeoJson(f), isNull);
    });

    test('devolve null quando o anel tem menos de 3 pontos', () {
      final f = featureValida();
      f['geometry'] = {
        'type': 'Polygon',
        'coordinates': [
          [
            [-52.0, -6.0],
            [-52.1, -6.1],
          ],
        ],
      };
      expect(AlertaDesmatamento.doGeoJson(f), isNull);
    });

    test('sobrevive a properties ausente', () {
      final f = featureValida()..remove('properties');
      final a = AlertaDesmatamento.doGeoJson(f);
      expect(a, isNotNull);
      expect(a!.bioma, 'Desconhecido');
      expect(a.areaHa, 0);
      expect(a.data, '');
    });

    // Revisão de 01/10/2026: 92 features do arquivo têm buracos, e eles eram
    // descartados — a área de dentro aparecia pintada como desmatada.
    test('guarda os anéis internos como buracos', () {
      final f = featureValida();
      (f['geometry'] as Map)['coordinates'] = [
        [
          [-53.0, -7.0],
          [-52.0, -7.0],
          [-52.0, -6.0],
          [-53.0, -6.0],
          [-53.0, -7.0],
        ],
        [
          [-52.7, -6.7],
          [-52.3, -6.7],
          [-52.3, -6.3],
          [-52.7, -6.7],
        ],
      ];
      final a = AlertaDesmatamento.doGeoJson(f);
      expect(a!.partes.single.contorno, hasLength(5));
      expect(a.partes.single.buracos, hasLength(1));
      expect(
        a.partes.single.buracos.single.first.longitude,
        closeTo(-52.7, 1e-9),
      );
    });

    test('properties em formato errado não derruba a feature', () {
      final lista = featureValida()..['properties'] = <Object>[];
      expect(AlertaDesmatamento.doGeoJson(lista)?.bioma, 'Desconhecido');

      final texto = featureValida();
      (texto['properties'] as Map)['areaha'] = '71.6';
      (texto['properties'] as Map)['view_date'] = '16/10/2026';
      final a = AlertaDesmatamento.doGeoJson(texto);
      expect(a!.areaHa, closeTo(71.6, 1e-9));
      // Data fora do formato fica vazia: o alerta aparece, mas fora do período.
      expect(a.data, '');
    });

    // Desde 03/11/2026 o site grava com `geometry: null` o alerta que não vira
    // polígono: o parser pula, e a legenda conta, como a do site.
    test('GeoJsonService conta à parte o alerta sem geometria', () {
      final arquivo = GeoJsonService.parsear(
        jsonEncode({
          'features': [
            featureValida(),
            {...featureValida(), 'geometry': null},
            {
              ...featureValida(),
              'geometry': {
                'type': 'Point',
                'coordinates': [1, 2],
              },
            },
            'não é uma feature',
          ],
        }),
      );
      expect(arquivo.alertas, hasLength(1));
      // A geometria malformada é pulada, sem contar como alerta sem geometria.
      expect(arquivo.semGeometria, 1);
    });

    test('GeoJsonService não estoura com arquivo fora do formato', () {
      final arquivo = GeoJsonService.parsear(jsonEncode({'type': 'nada'}));
      expect(arquivo.alertas, isEmpty);
      expect(arquivo.semGeometria, 0);
    });

    // O arquivo de verdade, cópia do site: até 02/11/2026 o app lia um
    // arquivo fixo de 2019 a 2023, com campos que pareciam do MapBiomas Alerta.
    test('o arquivo dos alertas é o do DETER dos últimos 12 meses', () {
      final arquivo = jsonDecode(
        File('assets/data/alertas-desmatamento.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(arquivo['fonte'], 'DETER/INPE, TerraBrasilis');
      final features = (arquivo['features'] as List)
          .cast<Map<String, dynamic>>();
      final alertas = [
        for (final f in features) ?AlertaDesmatamento.doGeoJson(f),
      ];
      // Nenhum alerta perdido na leitura, e todos com data dentro do período. O
      // que vem sem geometria é exceção: tem que ser pouco, e sem área, senão a
      // legenda somaria menos hectares que a do site.
      final semGeometria = features.where((f) => f['geometry'] == null);
      expect(alertas, hasLength(features.length - semGeometria.length));
      expect(semGeometria.length, lessThan(features.length / 100));
      for (final f in semGeometria) {
        expect((f['properties'] as Map)['areaha'] as num, 0);
      }
      expect(alertas.length, greaterThan(5000));
      expect(alertas.map((a) => a.bioma).toSet(), {
        'Amazônia Legal',
        'Cerrado',
      });
      final inicio = arquivo['inicio'] as String,
          fim = arquivo['fim'] as String;
      for (final a in alertas) {
        expect(
          a.data.compareTo(inicio) >= 0 && a.data.compareTo(fim) <= 0,
          isTrue,
          reason: '${a.data} fora de $inicio a $fim',
        );
      }
    });
  });

  group('tempoRelativoDesde', () {
    final agora = DateTime(2026, 10, 1, 12);
    String ha(Duration d) => tempoRelativoDesde(agora.subtract(d), agora);

    test('minutos, horas e dias', () {
      expect(ha(const Duration(seconds: 30)), 'agora mesmo');
      expect(ha(const Duration(minutes: 5)), 'há 5 min');
      expect(ha(const Duration(hours: 3)), 'há 3h');
      expect(ha(const Duration(days: 1)), 'há 1 dia');
    });

    // Revisão de 01/10/2026: entre 28 e 29 dias aparecia "há 0 mês".
    test('28 e 29 dias continuam em semanas', () {
      expect(ha(const Duration(days: 28)), 'há 4 semanas');
      expect(ha(const Duration(days: 29)), 'há 4 semanas');
      expect(ha(const Duration(days: 30)), 'há 1 mês');
      expect(ha(const Duration(days: 400)), 'há 1 ano');
    });
  });

  group('fotoConfiavel', () {
    test('aceita só o bucket de avatares do projeto', () {
      const nova = '${prefixoAvatares}abc/0f8e2c1a.webp';
      const antiga = '${prefixoAvatares}abc.png';
      expect(fotoConfiavel(nova), nova);
      expect(fotoConfiavel(antiga), antiga);
      expect(fotoConfiavel('https://rastreador.exemplo/pixel.png'), '');
      expect(fotoConfiavel(123), '');
      expect(fotoConfiavel(null), '');
    });
  });

  group('Env', () {
    test('sem --dart-define, reporta exatamente o que falta', () {
      // Os testes rodam sem env.json, então este é o caminho de falha real.
      expect(Env.completo, isFalse);
      // Os testes rodam na VM (nao web), entao a chave cobrada e a do Android.
      expect(Env.faltando, contains('FIREBASE_API_KEY_ANDROID'));
      expect(Env.faltando, contains('SUPABASE_PUBLISHABLE_KEY'));
    });

    test('no iPhone cobra a chave e o app do iOS, e não os do Android', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(
        Env.faltando,
        containsAll(['FIREBASE_API_KEY_IOS', 'FIREBASE_APP_ID_IOS']),
      );
      expect(Env.faltando, isNot(contains('FIREBASE_API_KEY_ANDROID')));
      expect(Env.faltando, isNot(contains('FIREBASE_APP_ID_ANDROID')));
    });
  });

  group('Widgets', () {
    testWidgets('Estrelas pinta 5 ícones', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Estrelas(valor: 3, somenteLeitura: true)),
        ),
      );
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));
    });

    testWidgets('Estrelas somente leitura não dispara aoMudar', (tester) async {
      var chamou = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Estrelas(
              valor: 0,
              somenteLeitura: true,
              aoMudar: (_) => chamou = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.star_rounded).first);
      await tester.pump();
      expect(chamou, isFalse);
    });

    testWidgets('Estrelas editável dispara aoMudar com a estrela tocada', (
      tester,
    ) async {
      var recebido = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Estrelas(valor: 0, aoMudar: (n) => recebido = n),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.star_rounded).first);
      await tester.pump();
      expect(recebido, 1);
    });

    testWidgets('TelaDeConfiguracao lista as variáveis ausentes', (
      tester,
    ) async {
      await tester.pumpWidget(
        const TelaDeConfiguracao(
          faltando: ['FIREBASE_API_KEY', 'SUPABASE_URL'],
        ),
      );

      expect(find.text('Faltam credenciais'), findsOneWidget);
      expect(find.text('FIREBASE_API_KEY'), findsOneWidget);
      expect(find.text('SUPABASE_URL'), findsOneWidget);
    });
  });
}
