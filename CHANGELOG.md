# CHANGELOG

## [03/09/2026]

### Adicionado

- Análise inicial do estudo de caso.
- Documentação inicial do projeto NutriScan.

## [10/09/2026]

### Adicionado

- Pesquisa sobre alergias alimentares, rotulagem e dificuldades na identificação de alergênicos.
- Análise de soluções existentes para identificação de alergênicos e restrições alimentares.
- Benchmark de aplicativos relacionados ao problema, incluindo Yuka, Open Food Facts e Spoonful.
- Criação de duas personas com base na pesquisa e no estudo de caso.
- Definição da persona prioritária e das principais necessidades que o NutriScan deve atender.
- Documentação da Atividade 02 nos arquivos de pesquisa, benchmark e personas.

## [17/09/2026]

### Adicionado

- Definição das principais funcionalidades do aplicativo NutriScan.
- Elaboração dos requisitos funcionais e não funcionais.
- Identificação das operações CRUD aplicáveis ao projeto.
- Priorização das funcionalidades em essenciais e importantes.
- Documentação da Atividade 03 no arquivo requisitos.md.
- Preparação da apresentação dos requisitos do projeto.

## [30/09/2026]

### Adicionado

- Desenvolvimento do protótipo de baixa fidelidade do aplicativo NutriScan.
- Definição das principais telas, organização dos elementos e fluxo de navegação.
- Desenvolvimento do protótipo de alta fidelidade com aplicação da identidade visual do projeto.
- Definição de cores, tipografia, ícones, componentes e elementos de interface.
- Representação das principais funcionalidades e interações do aplicativo.
- Evolução da proposta visual a partir do protótipo de baixa fidelidade.
- Documentação das principais decisões de UI/UX e arquitetura do sistema no arquivo justificativas.md.
- Adição dos protótipos de baixa e alta fidelidade à documentação do projeto.


## [06/11/2026]

### Adicionado
- Inicialização do projeto Flutter.
- Reorganização da estrutura de pastas e arquivos do projeto.
- Implementação da tela inicial do aplicativo, incluindo a funcionalidade de leitura de código de barras.
- Implementação internet status.

## [10/11/2026]

### Adicionado
- Implementação da tela de Perfil do usuário, com as versões "Monte seu perfil" (primeiro uso) e "Perfil" (edição).
- Cadastro das alergias e intolerâncias básicas como dados iniciais do banco local (SQLite).
- Vínculo das alergias, das restrições personalizadas e da opção "Avisar sobre traços" ao perfil do usuário.
- Sugestões ao digitar uma restrição personalizada, por nome ou nome alternativo (ex.: tartrazina sugere "Corante amarelo").
- Navegação da Home para o Perfil pelo chip do topo e pela barra inferior.
- Home passa a exibir a inicial e as restrições do perfil salvo.
- Widgets reutilizáveis de cabeçalho de página, card de seção, faixa informativa, botão principal e avatar.

## [23/11/2026]

### Adicionado
- Implementação do motor de verificação de alérgenos, cruzando os ingredientes do produto com as alergias do perfil.
- Leitura de código de barras na tela inicial com mobile_scanner (ML Kit).
- Consulta do produto no Open Food Facts com cache local para uso offline.

## [26/11/2026]

### Adicionado
- Telas de Histórico (F07): leituras agrupadas por dia (Hoje, Ontem, data), selos Seguro/Atenção/Contém alergênico, deslizar para apagar e "Desfazer", salvas em banco local próprio (nutriscan_history.db).
- Navegação da home para o histórico pelo botão Histórico da barra inferior.
- Cores de "Atenção" (warningStrong/warningSoft/warningDeep) em AppColors e estilo lightCaption em AppTextStyles, usados pelo Histórico sobre o tema claro (AppTheme.light).
- Testes do histórico (controller, banco local e tela).

## [30/11/2026]

### Adicionado
- Integração do motor de verificação de alérgenos com o perfil salvo e com o histórico: cada leitura analisada é registrada no histórico com o resultado do semáforo.
- Unificação da injeção de dependências em AppDependencies.
- Integração com o Firebase: conta do usuário no Firebase Authentication, vinculada ao nome e ao e-mail do perfil, e base colaborativa de produtos no Cloud Firestore.
- Digitação dos ingredientes na tela de resultado quando o produto não é encontrado ou vem sem ingredientes; o produto digitado é analisado e compartilhado com os outros usuários.
- Campo de e-mail no perfil.
- Tela de resultado em semáforo (verde, amarelo e vermelho) seguindo o Figma, no lugar do painel provisório: veredito, restrições verificadas, motivo por alergia, aviso de nome alternativo e "Ler outro produto".
- Nome e e-mail do perfil e produtos digitados que não chegaram ao Firebase (sem internet, por exemplo) são reenviados ao abrir o app e quando a conexão volta.
