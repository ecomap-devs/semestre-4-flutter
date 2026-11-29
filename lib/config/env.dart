/// Credenciais lidas em tempo de compilacao.
///
/// Nada de chave hardcoded: os valores entram por `--dart-define-from-file`.
///
///   flutter run   --dart-define-from-file=env.json
///   flutter build web --dart-define-from-file=env.json
///
/// `env.json` esta no .gitignore; `env.example.json` mostra os nomes.
///
/// Lembrete do que a versao React ensinou: estas chaves sao *publicas por
/// design* e vao para o bundle/APK de qualquer jeito. Tira-las do codigo evita
/// vazar no repositorio, mas quem protege o dado sao as Firestore Rules e o
/// RLS do Supabase.
library;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class Env {
  const Env._();

  // ── Firebase: chave e app por plataforma ────────────────────────────────
  //
  // Web, Android e iOS usam credenciais DIFERENTES, e nao e preciosismo: a
  // restricao de aplicativo do Google Cloud e exclusiva. A chave web e travada
  // por referenciador HTTP, e requisicao sem header `Referer` — que e o caso
  // de todo app nativo — seria recusada. A do Android, por package + SHA-1; a
  // do iOS, pelo bundle ID. Uma chave so para os alvos significa ou uma
  // desprotegida, ou outra quebrada.
  //
  // O `appId` tambem difere: sao tres apps registrados no mesmo projeto.

  static const _apiKeyWeb = String.fromEnvironment('FIREBASE_API_KEY_WEB');
  static const _apiKeyAndroid = String.fromEnvironment(
    'FIREBASE_API_KEY_ANDROID',
  );

  static const _appIdWeb = String.fromEnvironment('FIREBASE_APP_ID_WEB');
  static const _appIdAndroid = String.fromEnvironment(
    'FIREBASE_APP_ID_ANDROID',
  );

  static const _apiKeyIos = String.fromEnvironment('FIREBASE_API_KEY_IOS');
  static const _appIdIos = String.fromEnvironment('FIREBASE_APP_ID_IOS');

  /// O fim do nome das variaveis desta plataforma: `WEB`, `IOS` ou `ANDROID`.
  static String get _plataforma {
    if (kIsWeb) return 'WEB';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
  }

  static String get firebaseApiKey => switch (_plataforma) {
    'WEB' => _apiKeyWeb,
    'IOS' => _apiKeyIos,
    _ => _apiKeyAndroid,
  };

  static String get firebaseAppId => switch (_plataforma) {
    'WEB' => _appIdWeb,
    'IOS' => _appIdIos,
    _ => _appIdAndroid,
  };

  // ── Firebase: comum aos alvos ──────────────────────────────────────

  static const firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const firebaseAuthDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
  );
  static const firebaseStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );

  // ── Supabase ────────────────────────────────────────────────────────────
  //
  // As chaves `anon` viraram legado e foram desativadas neste projeto em
  // 08/09/2026. O formato atual e `sb_publishable_...`.

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Campos sem os quais o app nao sobe, ja resolvidos para a plataforma atual.
  static Map<String, String> get _obrigatorios {
    return {
      'FIREBASE_API_KEY_$_plataforma': firebaseApiKey,
      'FIREBASE_APP_ID_$_plataforma': firebaseAppId,
      'FIREBASE_MESSAGING_SENDER_ID': firebaseMessagingSenderId,
      'FIREBASE_PROJECT_ID': firebaseProjectId,
      'SUPABASE_URL': supabaseUrl,
      'SUPABASE_PUBLISHABLE_KEY': supabasePublishableKey,
    };
  }

  static List<String> get faltando => _obrigatorios.entries
      .where((e) => e.value.isEmpty)
      .map((e) => e.key)
      .toList();

  /// Falha explicita e cedo.
  ///
  /// Sem isto, uma variavel ausente vira string vazia e o app so quebra la na
  /// frente, no login — o mesmo modo de falha do `import.meta.env` na versao
  /// React, onde o build passava com a chave `undefined`.
  static bool get completo => faltando.isEmpty;
}
