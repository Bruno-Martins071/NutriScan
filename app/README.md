# NutriScan — aplicativo

App Flutter do NutriScan: leitura de código de barras e semáforo de alergênicos
para pessoas com alergias e intolerâncias alimentares. A documentação do projeto
(pesquisa, personas, requisitos, protótipos e justificativas de design) está em
[`../docs`](../docs).

## Como rodar

### Pré-requisitos

- Flutter 3.47 ou superior (`flutter --version`)
- Para Android: Android Studio com um emulador ou um aparelho com depuração USB
- Para iOS: Xcode e um simulador (apenas em macOS)
- Para web: Google Chrome

Confira o ambiente com `flutter doctor`.

### Passos

```bash
cd app
flutter pub get
flutter devices          # lista os aparelhos disponíveis
flutter run              # roda no aparelho padrão
flutter run -d chrome    # roda no navegador
```

A tela inicial abre a câmera traseira. Na primeira execução o sistema pede
permissão de câmera; se ela for negada, a tela mostra o fundo do protótipo no
lugar da pré-visualização. No navegador a câmera só funciona em `localhost` ou HTTPS.

### Firebase

O app usa o Firebase para a conta do usuário (Authentication) e para a base
colaborativa de produtos (Cloud Firestore). O perfil com as alergias, o
histórico e o cache de produtos continuam só no aparelho.

O app já está ligado ao projeto Firebase `nutriscan-d686a`: a configuração fica
em `lib/firebase_options.dart`, `android/app/google-services.json` e
`ios/Runner/GoogleService-Info.plist`, e não é preciso configurar nada para
rodar. Se o Firebase não inicializar (sem internet ou plataforma sem
configuração, como macOS e Windows), o app segue só com os dados locais.

No console, o projeto usa o provedor **Anônimo** do Authentication e as regras
de [`firestore.rules`](firestore.rules) no Firestore. Para apontar o app para
outro projeto, rode `flutterfire configure` na pasta `app`.

Dados gravados no Firestore:

- `users/{uid}`: nome e e-mail informados no perfil.
- `products/{código de barras}`: nome, marca e ingredientes digitados por um
  usuário quando o produto não existe no Open Food Facts, com o `uid` de quem
  contribuiu.

Segurança da base colaborativa (RNF16):

- O app nunca marca verde com uma lista vinda da base colaborativa, porque
  ninguém conferiu se ela bate com o rótulo. Ela pode dar vermelho ou amarelo;
  sem alergênico, o resultado é "NÃO CONFIRMADO" e o app sugere digitar os
  ingredientes do rótulo. O que a própria pessoa digita pode dar verde.
- Pelas regras do Firestore, só quem criou o registro de um código pode
  alterá-lo, ninguém apaga, e o registro precisa ter formato válido.

Publicar as regras (depois de qualquer mudança em `firestore.rules`):

```bash
firebase deploy --only firestore:rules --project nutriscan-d686a
```

Testar as regras no emulador local (projeto de demonstração, nada é
publicado; precisa de Java 21 ou mais novo):

```bash
npm --prefix firestore_rules_test install
firebase emulators:exec --only firestore --project demo-nutriscan \
  "npm --prefix firestore_rules_test test"
```

### Base de produtos embutida

O arquivo [`assets/data/products_seed.json`](assets/data/products_seed.json)
traz os produtos brasileiros mais escaneados no Open Food Facts, com
ingredientes e alergênicos. Na primeira abertura, o app copia esses produtos
para o banco local (`nutriscan_products.db`); assim a primeira leitura deles já
funciona sem internet (F03/F08). A cópia nunca substitui o que já está no
aparelho e, com internet, o produto ainda é atualizado pelo Open Food Facts.

Para gerar a base de novo (a versão muda e o app recarrega na próxima
abertura):

```bash
dart run tool/generate_product_seed.dart        # até 300 produtos
dart run tool/generate_product_seed.dart 500    # outra quantidade
```

O script só aceita produtos que a consulta online também aceitaria: com
ingredientes em português e alergênicos declarados. Os dados são do
[Open Food Facts](https://world.openfoodfacts.org), sob a licença
[ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

### Verificações

```bash
flutter analyze          # lint e erros estáticos
flutter test             # testes de widget
flutter build apk --debug
```

## Arquitetura

O projeto segue uma organização **feature-based com camadas** (apresentação,
domínio e dados). A ideia é que cada funcionalidade do app seja autocontida e
que a regra de negócio (o semáforo) não dependa de Flutter, banco ou câmera,
como descrito na seção 9 de [`justificativas.md`](../docs/justificativas.md).

```
lib/
├── main.dart                 # ponto de entrada
├── app.dart                  # MaterialApp: tema e rotas
├── core/                     # infraestrutura usada por todas as features
│   ├── theme/                # cores e tipografia do Figma
│   ├── routing/              # tabela de rotas
│   ├── widgets/              # widgets genéricos (ex.: borda tracejada)
│   ├── config/ constants/ di/ error/ extensions/ network/ utils/
├── shared/                   # modelos, serviços e repositórios usados por mais de uma feature
└── features/                 # uma pasta por funcionalidade
    ├── home/                 # câmera e leitura (tela inicial)
    ├── profile/              # restrições alimentares da pessoa
    └── auth/
```

### Camadas dentro de uma feature

```
features/home/
├── presentation/             # o que a pessoa vê
│   ├── pages/                # uma tela completa (HomePage)
│   ├── widgets/              # pedaços da tela (moldura de leitura, barra inferior…)
│   ├── controllers/          # estado da tela e reação a eventos
│   └── state/                # classes que descrevem o estado da tela
├── domain/                   # regra de negócio em Dart puro, sem Flutter
│   ├── entities/             # Produto, Perfil, Resultado…
│   ├── usecases/             # "analisar produto", "registrar leitura"…
│   └── repositories/         # contratos (interfaces) que o domínio precisa
└── data/                     # implementação dos contratos
    ├── models/               # conversão de/para JSON e banco
    ├── datasources/          # local (SQLite) e remote (quando houver)
    └── repositories/         # implementações das interfaces do domínio
```

A dependência só aponta para dentro: `presentation` conhece `domain`,
`data` implementa `domain`, e `domain` não conhece ninguém. Assim o motor do
semáforo pode ser testado sem emulador e a câmera ou o banco podem ser
trocados sem mexer na regra.

## Estrutura de testes

`test/` espelha `lib/`: cada feature tem `data`, `domain` e `presentation`.
Testes de domínio não precisam de Flutter; testes de tela usam `flutter_test`
com `testWidgets`. Hoje existe o teste da Home em
`test/features/home/presentation/home_page_test.dart`.
