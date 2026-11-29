import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/bioma.dart';

/// O que o arquivo dos alertas traz: os que dao para desenhar, e quantos vieram
/// sem geometria.
typedef AlertasDoArquivo = ({
  List<AlertaDesmatamento> alertas,
  int semGeometria,
});

/// Carrega os alertas de desmatamento do DETER/INPE dos ultimos 12 meses, uma
/// copia do arquivo do site.
///
/// O arquivo tem ~15 MB. Parsear isso na thread da UI trava a tela por
/// segundos — no navegador e no celular. Por isso o decode e o mapeamento
/// rodam num isolate (`compute`), que na web vira uma chamada assincrona
/// comum, mas mantem o codigo igual nos dois alvos.
class GeoJsonService {
  GeoJsonService({Future<String> Function()? lerArquivo})
    : _lerArquivo = lerArquivo ?? (() => rootBundle.loadString(_caminho));

  static const _caminho = 'assets/data/alertas-desmatamento.json';

  /// O servico do app inteiro. O `MapaScreen` sai da arvore a cada troca de
  /// aba, e ate 28/11/2026 cada visita criava um servico novo, com o cache
  /// vazio: voltar ao mapa parseava os 15 MB de novo.
  static GeoJsonService get compartilhado => _compartilhado;
  static GeoJsonService _compartilhado = GeoJsonService();

  /// Troca o servico do app por um com arquivo falso, nos testes.
  @visibleForTesting
  static set compartilhado(GeoJsonService servico) => _compartilhado = servico;

  final Future<String> Function() _lerArquivo;
  Future<AlertasDoArquivo>? _carregando;

  /// Le, parseia e devolve os alertas. O resultado fica guardado: trocar de
  /// aba e voltar nao paga o custo de novo, e duas chamadas ao mesmo tempo
  /// esperam a mesma leitura. Se falhar, nada fica guardado, e a proxima
  /// chamada tenta de novo.
  Future<AlertasDoArquivo> carregar() {
    final emAndamento = _carregando;
    if (emAndamento != null) return emAndamento;

    final novo = _lerEParsear();
    _carregando = novo;
    novo.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_carregando, novo)) _carregando = null;
      },
    );
    return novo;
  }

  Future<AlertasDoArquivo> _lerEParsear() async {
    final bruto = await _lerArquivo();
    return compute(parsear, bruto);
  }

  /// Roda fora da thread da UI.
  @visibleForTesting
  static AlertasDoArquivo parsear(String bruto) {
    final mapa = jsonDecode(bruto);
    if (mapa is! Map || mapa['features'] is! List) {
      return (alertas: const <AlertaDesmatamento>[], semGeometria: 0);
    }

    final out = <AlertaDesmatamento>[];
    var semGeometria = 0;
    for (final f in (mapa['features'] as List)) {
      if (f is! Map) continue;
      // O INPE publica alguns alertas sem poligono de verdade, e o site os grava
      // com `geometry: null`. Nao ha o que desenhar, mas contam na legenda, como
      // no site. Geometria malformada e outra coisa: e so pulada.
      if (f.containsKey('geometry') && f['geometry'] == null) {
        semGeometria++;
        continue;
      }
      // Uma feature que estoure de um jeito que o parser nao previu perde so
      // ela, nao o mapa inteiro.
      try {
        final alerta = AlertaDesmatamento.doGeoJson(
          Map<String, dynamic>.from(f),
        );
        if (alerta != null) out.add(alerta);
      } catch (_) {
        continue;
      }
    }
    return (alertas: out, semGeometria: semGeometria);
  }
}
