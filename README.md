<p align="center">
  <img src=".github/arte/banner.svg" alt="EcoMapBrasil — os alertas de desmatamento do DETER desenhados como mapa, ao lado do título" width="100%">
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white">
  <img alt="Android e iOS" src="https://img.shields.io/badge/plataforma-Android_%C2%B7_iOS-3ddc84?logo=android&logoColor=white">
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-Auth_%C2%B7_Firestore-ffca28?logo=firebase&logoColor=black">
  <img alt="Supabase" src="https://img.shields.io/badge/Supabase-Storage-3ecf8e?logo=supabase&logoColor=white">
  <img alt="Licença MIT" src="https://img.shields.io/badge/licen%C3%A7a-MIT-5b6270">
</p>

O **EcoMapBrasil** reúne num lugar só o que costuma estar espalhado em relatório e
planilha: **onde** o desmatamento acontece, **quais espécies** estão ameaçadas e o que dá
para fazer a respeito. É o Projeto Interdisciplinar de um grupo de cinco da FATEC, e
este repositório é **o app**, em Flutter: para Android, com o APK nas releases, e para
iPhone, testado no simulador da CI ([iOS](#-ios)).

O projeto tem duas faces sobre o mesmo backend: o **app**, daqui, e o **site**, que volta
a ser React, agora em Next.js, no
[semestre-4-nextjs](https://github.com/ecomap-devs/semestre-4-nextjs). Uma avaliação feita no celular
aparece no site, e vice-versa.

<p align="center">
  <img src=".github/arte/numeros.svg" alt="O EcoMapBrasil em números: alertas no mapa, hectares em alerta, anos de detecção, biomas, espécies no catálogo e testes" width="100%">
</p>

## 📱 O app

| Tela | O que tem |
|---|---|
| 🏠 **Início** | Abertura em tela cheia com fotos que se alternam, números do desmatamento, **mapa dos biomas** em que dá para tocar, espécies em destaque, gráfico de barras desenhado no canvas, linha do tempo de duas décadas, soluções práticas, **como denunciar** (os canais oficiais do Ibama) e as avaliações da comunidade |
| 🗺️ **Mapa** | Os **6 biomas** pelo limite do IBGE e a camada de **alertas do DETER (INPE)** dos últimos 12 meses (só Amazônia Legal e Cerrado, que é o que o DETER cobre), sobre mapa claro ou satélite. Painel com a lista de biomas e a linha do tempo (aba própria no celular), legenda dos alertas, e a ficha do bioma ao tocar: área, percentual desmatado e descrição |
| 🐆 **Animais** | Catálogo de **45 espécies** dos seis biomas, 27 delas na lista nacional de fauna ameaçada, com busca que ignora acento, filtros por bioma e status (inclusive "Só ameaçadas"), o status no Brasil (MMA) e no mundo (IUCN), a população onde há estimativa publicada (com a fonte) e as principais ameaças |
| 📷 **Fotos** | **Identificação de animal por foto**: tire uma foto ou escolha da galeria, e o Gemini diz qual é o animal, com o nome científico e o grau de confiança. Exige login |
| 👤 **Conta** | Cadastro e login por e-mail e senha, foto de perfil e **avaliações em estrelas**, salvas e lidas em tempo real |

O layout se adapta à largura: `NavigationBar` no celular, em pé ou deitado, `NavigationRail`
em tela larga (tablet), e grades que recalculam as colunas conforme o espaço. Tem **tema claro
e escuro**, que segue o do celular ou o que você escolher no botão da barra do topo, com as
mesmas cores do site.

## 🧭 Onde este repositório entra

```mermaid
flowchart LR
    subgraph faces[Duas faces, um backend]
        direction TB
        web["🌐 Site · Next.js + TypeScript<br/>semestre-4-nextjs · no endereço principal"]
        app["📱 App Android · Flutter<br/>este repositório"]
    end
    subgraph backend[Backend]
        direction TB
        auth[🔐 Firebase Auth]
        fs[(🗄️ Firestore)]
        sb[(🖼️ Supabase Storage)]
        fn["⚡ Edge Functions<br/>identificar-animal · enviar-avatar · apagar-conta"]
    end
    web --> auth & fs & sb & fn
    app --> auth & fs & sb & fn
    fn --> gemini["✨ Gemini"]
    regras["📜 firestore.rules<br/>versionadas aqui"] -. protege .-> fs
```

**Decidido em 30/09/2026:** o site volta a ser React, em **Next.js com TypeScript**,
hospedado no **Firebase Hosting** como site estático, e fica com o endereço principal
(`ecomapbrasil-17756.web.app`; desde 11/11/2026, `ecomapbrasil.web.app`), porque para site é a tecnologia mais adequada. O
Flutter fica com o que faz melhor: **o app Android**.

> [!NOTE]
> **A troca foi feita em 01/10/2026.** O endereço principal serve o site em Next.js, e
> este repositório não publica mais nada no Hosting: saíram o deploy, o preview por PR,
> o build web da CI e o check `Build web` da proteção da `main`. O código web do Flutter
> continua compilando (`flutter run -d chrome` serve para testar), só não é publicado.

**As regras do Firestore moram aqui e valem para os dois.** O banco é um só, então as
regras são uma só: duas cópias, uma em cada repositório, acabariam divergindo. Pelo
mesmo motivo as Edge Functions, que o site também chama, moram aqui: a da identificação
por foto, em [`supabase/functions/identificar-animal`](supabase/functions/identificar-animal),
a da foto de perfil, em [`supabase/functions/enviar-avatar`](supabase/functions/enviar-avatar),
e a que apaga o que a conta deixou no Supabase, em
[`supabase/functions/apagar-conta`](supabase/functions/apagar-conta).

## 🛠️ Stack

| Camada | Escolha | Por quê |
|---|---|---|
| **App** | Flutter 3.47 · Dart 3.13 · Material 3 | Um código para Android e iOS, com o mesmo visual do site |
| **Fontes** | Fraunces e Source Sans 3, em `assets/fonts/` | As do site; licença OFL, junto dos arquivos |
| **Mapa** | `flutter_map` + `latlong2` | O irmão do Leaflet usado no site, com os mesmos tiles (claro e satélite) |
| **Gráficos** | `CustomPainter` puro | Sem biblioteca de gráficos, como o SVG escrito à mão do original |
| **Conta e dados** | `firebase_auth` · `cloud_firestore` | Login por e-mail e senha e avaliações em tempo real |
| **Imagens** | `supabase_flutter` | Fotos das espécies e dos avatares |
| **Identificação por foto** | `image_picker` + Edge Function do Supabase + Gemini | A chave do Gemini fica no servidor, nunca no APK |
| **Links e telefones** | `url_launcher` | Fonte, crédito de foto e site abrem no navegador; o 0800 do Ibama e o 190 abrem o discador. Já vinha no APK pelo `supabase_flutter` |

## 🚀 Como rodar

> Pré-requisitos: Flutter 3.47+ e o Android SDK (emulador ou celular com depuração USB).

```bash
git clone https://github.com/ecomap-devs/semestre-4-flutter.git
cd semestre-4-flutter
flutter pub get

cp env.example.json env.json      # e preencha os valores
flutter run --dart-define-from-file=env.json
```

> [!IMPORTANT]
> O `--dart-define-from-file` **não é opcional**. Sem ele o app abre numa tela listando
> exatamente quais variáveis faltam, em vez de subir e quebrar lá na frente, no login.

<details>
<summary>Build, testes e o que rodar antes de abrir PR</summary>

```bash
flutter build apk --release --dart-define-from-file=env.json

dart format lib test     # o mesmo que a CI confere
flutter analyze          # tem que dar "No issues found!"
flutter test             # tem que passar inteiro
```

Use `dart format lib test`, e não `dart format .`: depois de um build Android, o `.`
entra em `build/` e tropeça em caminho longo no Windows.

</details>

## 🔑 Credenciais e segurança

O `env.json` fica fora do git, e o `env.example.json` mostra os nomes das variáveis.
Também ficam de fora, de propósito, os arquivos que as ferramentas geram **com as
chaves dentro**:

```
lib/firebase_options.dart              # o flutterfire configure gera com as chaves
android/app/google-services.json       # idem
ios/Runner/GoogleService-Info.plist    # idem
android/key.properties                 # senha do keystore de release
android/keystore/release.jks           # o keystore de release
```

> [!WARNING]
> **Chave pública de cliente não é segredo.** A `apiKey` do Firebase e a *publishable
> key* do Supabase vão dentro do APK de qualquer jeito, e APK se descompila. Quem protege
> o dado são as **Firestore Rules** e o **RLS do Supabase**.

<details>
<summary>Uma chave do Firebase por plataforma, e os keystores</summary>

A restrição de aplicativo do Google Cloud é **exclusiva**: uma chave travada por
referenciador HTTP recusa requisição sem `Referer`, que é o caso de todo app nativo. Por
isso web, Android e iOS têm chaves diferentes, e três apps registrados no Firebase.

| Variável | Restrição |
|---|---|
| `FIREBASE_API_KEY_WEB` | Referenciador HTTP (`*.web.app`, `*.firebaseapp.com`, `localhost`) + 4 APIs |
| `FIREBASE_API_KEY_ANDROID` | Package + SHA-1 dos certificados de debug **e** de release + 4 APIs |
| `FIREBASE_API_KEY_IOS` | Bundle ID `br.com.ecomapbrasil.ecomapbrasil` + 4 APIs |

As 4 APIs liberadas nas três chaves são **Identity Toolkit**, **Token Service**, **Cloud
Firestore** e **Firebase Installations**. Se o app passar a usar outra API do Google, ela
tem de entrar nas três, ou a chamada volta com `403`. Para testar uma chave sem emulador,
mande pelo `curl` os cabeçalhos que o app mandaria: `Referer` na web, `X-Android-Package`
e `X-Android-Cert` no Android, `X-Ios-Bundle-Identifier` no iOS.

`Env` escolhe a chave pela plataforma, e o ramo que não vale é eliminado no build.

- **Keystore de debug** compartilhado e versionado em `android/keystore/debug.jks`, para
  que os cinco assinem com o mesmo certificado e o SHA-1 cadastrado sirva para todos.
- **Keystore de release** fora do repositório. Perdê-lo significa nunca mais atualizar um
  app já instalado; e se ele for regerado, **o SHA-1 novo precisa entrar na chave
  Android**, ou o login para de funcionar no APK assinado. A CI usa uma cópia guardada no
  GitHub ([A chave de assinatura](RELEASES.md#a-chave-de-assinatura)).
- **Release sem `android/key.properties` falha de propósito.** Até 01/10/2026 ele caía
  no keystore de debug, que é público: qualquer pessoa conseguiria assinar um APK com a
  mesma identidade. Para testar sem a chave, use o build de debug.

As `anon` keys do Supabase foram **desativadas** em 08/09/2026, e o projeto usa a
`sb_publishable_...`.

A chave do **Gemini** não está no `env.json` e nunca vai para o APK: é secret do
Supabase (`GEMINI_API_KEY`), lida só pela Edge Function `identificar-animal`, que
também confere o ID token do Firebase de quem chama. Os secrets que ela usa estão no
cabeçalho de [`index.ts`](supabase/functions/identificar-animal/index.ts).

</details>

<details>
<summary>As regras do Firestore</summary>

Versionadas em [`firestore.rules`](firestore.rules), testadas no emulador em
[`firestore-testes/`](firestore-testes) e publicadas com
`firebase deploy --only firestore:rules`. Mudou como o app (ou o site) lê ou grava um
dado? A regra muda no mesmo PR, com um caso novo nos testes.

- `avaliacoes`: leitura pública. **Uma por pessoa:** a nova tem id = uid de quem avalia.
  Criação e edição seguem o mesmo esquema (nota inteira de 1 a 5, comentário de 1 a
  2.000 caracteres, nome de 1 a 200, sem campos extras), com a hora do servidor. A
  `photoURL` só pode ser vazia ou do bucket de avatares.
- `usuarios/{uid}`: só o dono lê e escreve, com esquema. **O e-mail não é gravado ali**
  desde 09/09/2026: ele já vive no Firebase Auth, e nada no app lê essa coleção.
- Qualquer outra coleção nasce fechada.

```bash
cd firestore-testes && npm install && npm test   # precisa de Java 21+
```

As políticas do bucket `avatars` do Supabase estão em [`supabase/avatars.sql`](supabase/avatars.sql).
O que mais foi aplicado à mão no banco está ao lado, em `supabase/`, um arquivo por mudança. Um
exemplo é [`rls-auto-enable.sql`](supabase/rls-auto-enable.sql), que atendeu ao Advisor de
segurança em 10/11/2026: o comando `npx supabase db advisors` lista os avisos.

**A foto de perfil sobe pela função `enviar-avatar` (10/11/2026).** Até aqui o bucket
aceitava arquivo novo de qualquer pessoa, até sem login, porque o Supabase não sabe quem
está logado no Firebase, e não havia limite de quantidade. A função confere:
- o ID token do Firebase;
- o tipo pelos bytes (JPEG, PNG ou WebP), e não pelo que o cliente declara;
- o tamanho, de até 1 MB;
- o limite de 5 fotos por pessoa por dia (`supabase/limite-avatar.sql`).

Ela grava com a chave secreta e apaga as fotos anteriores da mesma pessoa, que só existem
quando um cadastro falhou no meio. Para publicar, a ordem está no cabeçalho de
[`index.ts`](supabase/functions/enviar-avatar/index.ts). O envio direto ao bucket só fecha
por último, com [`supabase/avatars-so-pela-funcao.sql`](supabase/avatars-so-pela-funcao.sql),
depois que o site e uma versão nova do app usarem a função.

**Apagar a conta (11/11/2026).** O botão fica no menu da conta, no app e no site, e pede a
senha de novo. Ele apaga, nesta ordem:
1. pela função [`apagar-conta`](supabase/functions/apagar-conta/conta.ts): as fotos de perfil
   (a pasta `<uid>/` e o `<uid>.<ext>` da raiz, formato de antes de 01/10/2026) e a linha da
   conta em `uso_avatar` e `uso_identificacao`. Ela exige login de até 5 minutos, pelo
   `auth_time` do token;
2. as avaliações da conta, inclusive as antigas, de id aleatório;
3. o perfil em `usuarios/{uid}`, que as regras deixam o dono apagar;
4. por último, o usuário no Firebase Auth.

Se uma etapa falhar, as seguintes não rodam, e tentar de novo é seguro. A ordem e as
mensagens estão em `AuthService.apagarConta` (`lib/services/auth_service.dart`), com testes.

</details>

## 🔄 CI e deploy

Tudo automático, em [`.github/workflows/`](.github/workflows/):

| Quando | O que roda |
|---|---|
| **Push ou PR** | `dart format` · `flutter analyze` · `flutter test` · build APK · testes das regras do Firestore no emulador |
| **Push ou PR** (workflow `iOS`, num Mac da CI) | build iOS sem assinatura · o app de verdade no simulador do iPhone, passando pelas quatro abas, com os prints |
| **Tag `v*.*.*`** | `flutter test` · APK de release assinado · release com o APK e as notas dos PRs |

O **APK debug** fica anexado à execução da CI por 14 dias: dá para baixar e instalar no
celular sem ter Flutter montado. Os secrets viram `env.json` dentro da CI e **nunca**
entram no repositório.

A `main` é protegida: PR obrigatório, **1 aprovação** e os checks `Análise e testes` e
`Build APK` passando.

## 🏷️ Versões e releases

**Para instalar o app,** baixe o APK da [última release](https://github.com/ecomap-devs/semestre-4-flutter/releases/latest),
num celular Android 7 ou mais novo. O app não está na Play Store, então o Android pode pedir
permissão para instalar.

**Para lançar uma versão,** siga o guia **[RELEASES.md](RELEASES.md)**. Qualquer pessoa com
escrita no repositório consegue, sem ter a chave de assinatura na máquina:

1. Num PR, suba `version` no `pubspec.yaml`, por exemplo para `1.1.0+2`. O número depois do `+`
   tem que crescer em toda versão.
2. Depois do merge, crie a tag na `main`, pelo `git`:

   ```bash
   git switch main
   git pull
   git tag v1.1.0
   git push origin v1.1.0
   ```

O GitHub roda os testes, compila, confere a assinatura e publica o APK. Um merge sozinho não
chega a quem já instalou, porque o app não se atualiza sozinho.

## 🍎 iOS

O app compila para iPhone desde 28/11/2026 (`ios/`, iOS 15 ou mais novo, o mínimo do
Firebase). Ninguém do grupo tem Mac, então quem compila e testa é um Mac do GitHub Actions,
no workflow [`iOS`](.github/workflows/ios.yml):

1. compila para o aparelho, em release e **sem assinatura**, o que prova que o código serve
   para um iPhone de verdade;
2. abre o app no simulador do iPhone, com o Firebase e o Supabase de verdade, e passa pelas
   quatro abas ([`integration_test/app_test.dart`](integration_test/app_test.dart)). Só
   lê dados: não entra em conta nem grava nada;
3. guarda um print de cada aba como artefato da execução (`ios-capturas`), por 14 dias.

O mesmo teste roda num Android ligado ao computador:

```bash
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart --dart-define-from-file=env.json
```

**O que ainda não dá:** instalar num iPhone. Fora da App Store, a Apple só deixa instalar
app assinado, e assinar exige um Mac com Xcode e uma conta Apple (a gratuita assina para o
próprio aparelho, por 7 dias) ou o Apple Developer Program, de US$ 99 por ano, que também
abre o TestFlight. Por isso as releases continuam só com o APK.

O que muda no iPhone e já está tratado:
- a chave e o app do Firebase são outros (`FIREBASE_API_KEY_IOS` e `FIREBASE_APP_ID_IOS`,
  também nos secrets da CI);
- os pedidos de permissão da câmera e da galeria, em português, estão no
  `ios/Runner/Info.plist`;
- o ícone sai do mesmo `tool/icone/gerar.py` dos ícones do Android.

## 📁 Estrutura

<details>
<summary>As pastas de <code>lib/</code> e <code>assets/</code></summary>

```
lib/
├── config/env.dart            credenciais via --dart-define, com checagem
├── data/                      dados estáticos, os mesmos do site
│   ├── animais_data.dart        catálogo de espécies
│   ├── especies_data.dart       status no MMA e na IUCN (cópia do site)
│   ├── prodes_data.dart         desmatamento do PRODES por bioma (cópia do site)
│   ├── biomas_data.dart         os 6 biomas: área e percentual do PRODES
│   ├── biomas_contornos.dart    limite do IBGE (gerado por tool/biomas/gerar.mjs)
│   ├── linha_do_tempo.dart      marcos calculados do PRODES
│   ├── denuncia_data.dart       canais oficiais de denúncia (cópia do site)
│   ├── legal_data.dart          política de privacidade e termos (gerado por tool/legal/copiar.mjs)
│   └── home_data.dart           os números, os destaques e as soluções
├── models/                    Animal · Bioma · AlertaDesmatamento · Avaliacao · Identificacao
├── services/                  Firebase · avaliações · leitura do GeoJSON · identificação por foto · sem_metadados
├── screens/                   app_shell · home · mapa · animais · fotos · legal (privacidade e termos)
├── theme/app_theme.dart       paletas clara e escura, escala tipográfica e breakpoints, iguais aos do site
└── widgets/
    ├── charts/                  barras · mapa dos biomas
    ├── abertura.dart            a abertura da Home, com as fotos que se alternam
    ├── animacao_na_tela.dart    revela ao entrar na tela, sem timer
    ├── imagem_com_reserva.dart  foto de rede que cai num placeholder se falhar
    └── auth_modal.dart · reviews_section.dart · estrelas.dart · …

assets/
├── data/alertas-desmatamento.json   alertas do DETER/INPE dos últimos 12 meses (cópia do site)
├── fonts/                           Fraunces e Source Sans 3, com as licenças OFL
└── img/                             logo.png e pino.png, o pino da barra e do rodapé (tool/icone/gerar.py)
```

</details>

## 📊 Sobre os dados

A camada de alertas é o **DETER (INPE)** dos últimos 12 meses: os alertas de
desmatamento e de mineração, só na Amazônia Legal e no Cerrado (o DETER não cobre os
outros biomas), com a área, o município, a UF e a data de cada um. O arquivo é cópia do
site, gerado lá por `scripts/deter/gerar.py` a partir do GeoServer do TerraBrasilis. Tem
15 MB e cerca de 2 MB compactado. A cópia atual é de 02/11/2026, da versão anterior do
gerador: os alertas são os mesmos do site, e só as geometrias mudaram lá, com a topologia
corrigida em 03/11/2026. Até 02/11/2026 o app usava um arquivo fixo, de 2019 a
2023, que pelos campos (`ANODETEC`, `VPRESSAO`) parecia ser do MapBiomas Alerta e
aparecia como "DETER-B".

Os contornos dos biomas são o limite oficial do **IBGE** ("Biomas do Brasil",
1:5.000.000), simplificados para o mapa por [`tool/biomas/gerar.mjs`](tool/biomas/gerar.mjs),
que diz como refazê-los. O site usa a mesma receita.

Desde 28/10/2026 os demais números são os mesmos do site, com a mesma fonte:

| No app | De onde vem |
|---|---|
| Percentual desmatado e área de cada bioma | **PRODES (INPE)**: tudo o que já foi mapeado como desmatado, só períodos consolidados, ÷ área do bioma no IBGE (2019) |
| Números da Home, "Área desmatada por bioma" e "Desmatado no último ano medido" | PRODES, por bioma, no período mais recente que os seis já têm consolidado |
| Linha do tempo (Home e mapa) | Calculada em `lib/data/linha_do_tempo.dart` da taxa oficial da Amazônia Legal e do acumulado por bioma. Só PPCDAm, Moratória da Soja e Código Florestal são escritos à mão, sem número |
| Status das espécies e "1.259 espécies ameaçadas" | Lista nacional do **MMA** (avaliação de 2021); fora dela, "Não ameaçada". No mundo, a Lista Vermelha da **IUCN**, pelo GBIF |
| População de uma espécie | Só onde há estimativa publicada, com a fonte na ficha |
| Como denunciar | `lib/data/denuncia_data.dart`, cópia do `denuncia.ts` do site: Fala.BR, a Central de Atendimento do Ibama e o 190, conferidos na página [Apresentar denúncia ambiental](https://www.gov.br/pt-br/servicos/apresentar-denuncia-ambiental) do gov.br, com a data da conferência |
| Fotos das espécies | Todas do **Wikimedia Commons**, com autor, licença e link na ficha e sobre a foto na abertura da Home (`credito` em `animais_data.dart`), como as licenças Creative Commons exigem. Até 10/11/2026 as sete primeiras eram do bucket `animals` do Supabase, sem origem registrada |
| Foto da seção "Passe adiante" | Bruno Kelly/Amazônia Real, do **Wikimedia Commons** (CC BY 2.0), com o crédito na própria seção (`home_data.dart`) |

`prodes_data.dart`, `especies_data.dart`, `denuncia_data.dart` e o arquivo dos alertas
são **cópia** do que o site tem (`prodes.ts`, `especies.ts`, `denuncia.ts` e
`public/alertas-desmatamento.json`). Os workflows de lá rodam todo dia 1º e abrem uma
issue quando o INPE ou o MMA publicam dado novo. Quando o site atualizar, copie de novo e
rode os testes: `test/dados_test.dart` fixa os números que o site mostra, e
`test/widget_test.dart` lê o arquivo dos alertas inteiro, então a diferença aparece lá. Alerta
com `geometry: null`, que o site grava desde 03/11/2026 quando o polígono do INPE não fecha, não
é desenhado, mas conta na legenda, como no site. Até 28/10/2026 eram
valores de referência herdados do React, e alguns muito longe do real: a Amazônia
aparecia 78% desmatada (o PRODES mede 20%) e cada espécie tinha uma série de população
inventada.

## 🔏 Privacidade e termos

A **política de privacidade** e os **termos de uso** são os mesmos do site
([/privacidade](https://ecomapbrasil.web.app/privacidade) e
[/termos](https://ecomapbrasil.web.app/termos)) e valem para os dois. No app, abrem
por cima da tela atual pelos atalhos do rodapé do Início e da tela Animais, pelo aviso do
cadastro e pelo "Como tratamos a foto" da tela Fotos.

O texto é **gerado**, não digitado: `node tool/legal/copiar.mjs <pasta do semestre-4-nextjs>`
lê o `src/dados/legal.ts` do site e escreve `lib/data/legal_data.dart` com as mesmas
strings. Link para fora abre no navegador (até 10/11/2026, copiava o endereço); link para
outra seção rola até ela. `test/legal_test.dart` confere que toda âncora aponta para uma
seção que existe.

**Links e telefones (10/11/2026).** Tudo o que sai do app passa por `abrirLink`
(`lib/services/abrir_link.dart`): `https:` abre no navegador do celular e `tel:` abre o
discador com o número, sem ligar. Outro esquema (`javascript:`, `intent:`) não chega ao
sistema. Se o aparelho não tiver quem abra, o endereço ou o número vai para a área de
transferência, com um aviso. Os créditos e as fontes seguem o site: o link fica no nome do
autor e da fonte (`TextoComLinks`). Nos canais de denúncia, o toque longo copia o número.

**Fotos sem metadados (02/11/2026).** O `image_picker` do Android, ao reduzir a foto,
copia o EXIF da original, inclusive o GPS. O avatar ia assim para o bucket público e a
foto de identificação assim para o Gemini; o site já tirava. Agora as duas passam por
`lib/services/sem_metadados.dart`: no JPEG saem EXIF, XMP, IPTC e comentários, e fica
só a orientação; outro formato é redesenhado em PNG. Testado com uma foto de GPS e
orientação 6 (`test/fixtures/gps_orientacao6.jpg`): o GPS some e a foto continua de pé.

## 🤝 Contribuindo

As regras do repositório estão no **[AGENTS.md](AGENTS.md)**: convenções de código,
padrão de commit, o que roda na CI e o que nunca pode ser commitado. Valem para os cinco
do grupo e para qualquer assistente de IA.

Em resumo: branch a partir da `main` (`feat/`, `fix/`, `docs/`), formato, análise e
testes verdes, e a revisão de alguém do grupo para mergear.

## 🎨 As artes deste README

O banner e os números são gerados do próprio repositório, sem dependência nenhuma:

```bash
node .github/arte/gerar.mjs
```

O banner desenha os 40 mil alertas do DETER no lugar onde cada um foi detectado, e o
cartão conta espécies, biomas e testes **nos arquivos**, sem número digitado à mão. O
gerador é determinístico: com o repositório igual, as artes saem byte a byte iguais, e
as animações respeitam `prefers-reduced-motion`.

O ícone do app é o pino da logo, gerado por `tool/icone/gerar.py`, que diz como refazer.

## 👥 Equipe

**Vinicius** · **Bruno** · **Cesar** · **João Flávio** · **João Gabriel**

A versão React do semestre anterior está em
[JoaoAlane/EcoMapBrasil](https://github.com/JoaoAlane/EcoMapBrasil).

## 📄 Licença

[MIT](LICENSE). Projeto acadêmico, sem fins lucrativos.
