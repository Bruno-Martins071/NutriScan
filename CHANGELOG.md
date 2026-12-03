# CHANGELOG

## [03/12/2026]

### Adicionado

- Aplicativo Flutter organizado por funcionalidades e camadas de apresentação, domínio e dados.
- Scanner de código de barras com troca de câmera e consulta de produtos.
- Perfil local de alergias e intolerâncias com restrições personalizadas.
- Motor de análise de alergênicos, traços e dados inconclusivos.
- Semáforo de segurança e telas de detalhamento do resultado.
- Histórico local de leituras com exclusão e opção de desfazer.
- Integração com Open Food Facts, Firebase Authentication anônima e Cloud Firestore.
- Cache SQLite e fila local para compartilhamento posterior de contribuições.
- Testes automatizados das camadas de dados, domínio e apresentação.
- Documentação técnica: casos de uso, classes, bancos de dados, mapeamento Dart–Firestore, navegação, escopo, EAP e sprints.

### Alterado

- Regras de negócio atualizadas para nunca apresentar resultado seguro quando os dados forem insuficientes.
- README atualizado com índice dos artefatos técnicos e instruções do aplicativo.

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
- Base de produtos embutida (F03/F08): `assets/data/products_seed.json` com os produtos brasileiros mais escaneados no Open Food Facts, carregada no banco local na primeira abertura. A primeira leitura desses produtos funciona sem internet.
- Script `tool/generate_product_seed.dart` para gerar a base de novo a partir do Open Food Facts.
- Histórico (F07): tocar numa leitura reabre a tela de resultado, com "Lido hoje às 09:41" no cabeçalho e "Voltar ao histórico" no botão. A análise usa o produto guardado no aparelho e o perfil atual, funciona offline e não grava uma nova leitura.
- Tela "Digitar ingredientes" seguindo o protótipo do Figma, aberta pelo botão "Código não lê? Digitar ingredientes" da câmera e pelo "Digitar ingredientes do rótulo" do resultado. É uma tela inteira (antes era um painel escuro que subia de baixo), com nome do produto, campo de ingredientes com contador e o quadro "Encontrado enquanto você digita": as restrições do perfil achadas no texto aparecem em vermelho com o trecho do rótulo ("Glúten · farinha de trigo"), traços em amarelo e alergênicos fora do perfil em cinza. Pela câmera, a análise é feita na hora e entra no histórico como "Produto digitado", sem ir para a base; pelo resultado, com o código já lido, a lista é salva e compartilhada.

## [01/12/2026]

### Adicionado
- Leitura de QR Code (RF06): aceita os dígitos do GTIN, o padrão GS1 Digital Link (`https://…/01/07891000100103`) e a string de elementos GS1 (`(01)…`). Os dígitos verificadores são validados. Um QR que não identifica um produto, como o site da marca, mostra um aviso e a câmera continua lendo.
- Vibração leve quando o resultado aparece (RNF04), junto com cor, ícone e texto.
- Cache primeiro (RNF07): um produto que já está no aparelho aparece na hora, mesmo vencido, e é atualizado em segundo plano para as próximas leituras. Tempo máximo de espera reduzido de 10 s para 4 s no Open Food Facts e para 3 s na base colaborativa.
- Tela "Ingredientes" (detalhamento) seguindo o protótipo do Figma, aberta pelo "Ver ingredientes" do resultado no lugar do painel com o texto corrido. Mostra o produto com a cor do veredito, a legenda e a lista separada em ingredientes, cada um marcado como sem nada do perfil (verde), com alergênico do perfil (vermelho, com a restrição e o termo achado, como "Lactose · contém leite"), com traços (amarelo) ou com alergênico fora do perfil (cinza). O quadro "Declarado pelo fabricante" traz as frases "Contém…/Pode conter…" do rótulo e as tags do Open Food Facts. A marcação segue a análise do produto inteiro: num leite com "zero lactose" no rótulo, o leite não aparece como lactose.
- Layout responsivo (RNF08): a câmera, o resultado, o histórico, o perfil e os formulários se ajustam a celulares de 320 dp até tablets, em pé e deitados, e à fonte do sistema até 2×. A moldura de leitura encolhe em telas baixas; deitado, moldura e instruções ficam lado a lado. Um teste cobre 6 tamanhos de tela × 3 tamanhos de fonte em todas as telas.
- Origem dos dados do produto (RNF16): oficial (Open Food Facts e base embutida), digitado pelo usuário ou base colaborativa. Dados da base colaborativa podem dar vermelho ou amarelo, mas nunca verde: sem alergênico, o resultado é "NÃO CONFIRMADO". Quando há duas listas, vale a mais confiável.
- Regras do Firestore: só quem criou o registro de um produto pode alterá-lo, ninguém apaga, e o formato é validado. Testes das regras no emulador em `app/firestore_rules_test/`.
- A base embutida tem 145 produtos: os que tinham ingredientes em português e alergênicos declarados entre os 2.000 brasileiros mais escaneados no Open Food Facts.
### Corrigido
- Restrição digitada com o nome comum de uma alergia da lista agora marca essa alergia. Antes, quem digitava "Leite" ficava só com essa palavra, e um produto com lactose, manteiga ou whey dava verde. "Leite", "APLV" e "Caseína" viram "Leite (proteína)"; "Intolerância à lactose" vira "Lactose"; plurais e sinônimos ("Ovos", "Nozes", "Doença celíaca"…) também. Perfis antigos com "Leite" personalizado passam a ser analisados como a alergia da lista.
- Lista de ingredientes que o motor não reconhece por inteiro ("Fibras, grãos") dizia "Este produto está sem a lista de ingredientes", mesmo com a lista digitada ou vinda do Open Food Facts. Agora o resultado mostra "NÃO DEU PARA CONFIRMAR" e diz o que não foi reconhecido ("Não reconhecemos \"fibras\" e \"grãos\""). Quando a lista foi digitada pela pessoa, o botão vira "Revisar ingredientes" e abre a tela com a lista já preenchida.
- O motor deixava de marcar verde por falhas de leitura: o rótulo "Alérgicos:", "e derivados" e "Sem glúten" eram lidos como ingredientes, e formas de ingrediente conhecido ("leite em pó integral", "creme de leite", "soro de leite em pó", "leite pasteurizado") não eram reconhecidas. Também passam a ser reconhecidos alho, cebola, tomate, salsa, água gaseificada, ácido cítrico, citrato de sódio, cloreto de sódio, cloreto de cálcio, goma guar, goma xantana e carragena. Exemplo: o leite condensado Italac dava amarelo para quem marcou só glúten e agora dá verde. Aditivos que podem esconder alergênico, como aromatizante e amido modificado, continuam impedindo o verde.
- "Manteiga de cacau", "manteiga vegetal" e leites vegetais ("leite de coco", "leite de soja", "leite de amêndoas"…) deixam de contar como leite. Antes, todo chocolate amargo dava vermelho para lactose e para proteína do leite.
- "Ver ingredientes" no cartão de motivos do resultado volta a ficar na ponta direita do cartão.
- "Leite (proteína)" passa a alertar "lactose", e "Lactose" passa a alertar "whey", os dois derivados de leite.
- Produtos zero lactose deixam de dar vermelho para quem marcou só "Lactose". Com "zero lactose", "sem lactose", "isento de lactose" ou "deslactosado" no rótulo, leite e derivados não contam; só com "enzima lactase" o resultado fica amarelo ("O rótulo cita: leite, enzima lactase"), porque a enzima não garante que a lactose acabou. "Lactose" na lista de ingredientes ou "contém lactose" continua vermelho, e quem marcou "Leite (proteína)" continua vendo vermelho em todos eles.

### Removido
- Chave "Avisar sobre traços" do perfil: o motor de análise não a lia, e "pode conter" sempre fica amarelo. A coluna `warn_about_traces` continua no banco, sem uso, para não exigir migração.

## [03/12/2026]

### Corrigido
- Quase todo produto dava "NÃO DEU PARA CONFIRMAR": dos 145 produtos da base embutida, 138 ficavam amarelos por ingrediente não reconhecido. O motor agora lê o rótulo como ele é escrito: parênteses e colchetes ("minerais (carbonato de cálcio e ferro)"), a função do aditivo antes do nome ("emulsificante lecitina de soja", "regulador de acidez ácido cítrico"), "fermentos químicos: …", códigos INS, "enriquecida com ferro e ácido fólico", percentuais e quantidades.
- Vocabulário de ingredientes reconhecidos ampliado de 26 para cerca de 500 nomes (vitaminas e minerais, fosfatos, conservadores, edulcorantes, espessantes, corantes, frutas, legumes, temperos e carnes), escolhidos pelos termos mais frequentes na base embutida e em uma amostra de 620 produtos brasileiros do Open Food Facts. A lista fica em `known_ingredients.dart`.
- Ingredientes de origem incerta só impedem o verde para as alergias que podem esconder: "óleo vegetal" e "gordura vegetal" para soja, amendoim, castanhas e gergelim; "amido", "amido modificado", "maltodextrina" e "xarope de glicose" para glúten; "lecitina" para soja e ovo; corante caramelo para sulfitos; "gelatina" para peixe. Com restrição personalizada no perfil, todos bloqueiam.
- Aromas e aromatizantes, "especiarias", "condimento preparado" e a função sem o nome do aditivo ("corante", "acidulante") continuam impedindo o verde.
- "Ricota", "coalhada", "mussarela", "parmesão" e "cheddar" passam a contar como leite, e "farinha de rosca" como glúten. Antes davam amarelo.
