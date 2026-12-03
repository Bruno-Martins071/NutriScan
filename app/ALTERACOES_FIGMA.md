# Alterações e melhorias em relação ao protótipo do Figma

## 1. Objetivo

Este documento apresenta as alterações realizadas durante o desenvolvimento do aplicativo que não estavam previstas no protótipo original do Figma.

As modificações foram implementadas com o objetivo de melhorar a experiência do usuário, garantir a consistência das informações, atender aos requisitos técnicos e contemplar cenários de utilização não previstos inicialmente no protótipo.

## 2. Alterações implementadas

### 2.1. Tela de leitura de código de barras

- Adição de um botão que permite alternar entre as câmeras frontal e traseira do dispositivo.
- Essa funcionalidade não estava prevista no Figma e foi implementada para proporcionar maior flexibilidade e melhorar a experiência do usuário durante a leitura.

### 2.2. Tela de perfil — Gerenciamento de restrições alimentares

- Ao inserir uma restrição que já está presente na lista de restrições predefinidas, como "Soja", o componente correspondente (chip) é selecionado automaticamente, evitando a criação de registros duplicados.
- Ao tentar cadastrar uma restrição personalizada que já existe, o aplicativo apresenta a mensagem: "Essa restrição já está na lista.".
- Essas validações não estavam previstas no Figma e foram implementadas para garantir a consistência dos dados e evitar redundâncias.

### 2.3. Tela inicial (Home)

- Quando não existe um perfil cadastrado, o componente superior e o atalho de acesso ao perfil apresentam a mensagem "Monte seu perfil", acompanhada de um ícone de usuário em substituição à inicial do nome.
- Quando o usuário possui mais de duas restrições alimentares cadastradas, são exibidas apenas as duas primeiras, acompanhadas de um contador que representa a quantidade de restrições adicionais.

Exemplo: `Glúten · Lactose +2`

- Essas alterações foram realizadas para contemplar diferentes estados do aplicativo e evitar a sobrecarga de informações na interface.

### 2.4. Tela de perfil — Identificação e privacidade

- Inclusão de um campo opcional de e-mail no painel de identificação do usuário, utilizado para identificar a conta no Firebase.
- Atualização do aviso de privacidade, esclarecendo que as informações relacionadas às alergias e restrições alimentares permanecem armazenadas localmente no dispositivo, enquanto o nome e o e-mail são utilizados para identificação da conta.
- Essas alterações não estavam previstas no Figma e foram necessárias para atender aos requisitos de integração e transparência no tratamento dos dados.

### 2.5. Tela de resultado — Cadastro manual de ingredientes

- Quando um produto não é encontrado na base de dados ou não possui informações sobre seus ingredientes, o aplicativo disponibiliza a opção "Digitar ingredientes".
- Essa funcionalidade permite que o usuário informe manualmente o nome do produto e sua lista de ingredientes.
- As informações inseridas são analisadas imediatamente pelo motor de verificação de restrições alimentares e compartilhadas com a base de dados colaborativa.
- A funcionalidade não estava prevista no Figma e foi implementada para reduzir as limitações decorrentes da ausência de informações na base de dados.

### 2.6. Tela de resultado — Adequação das informações exibidas

- Alteração do cabeçalho do resultado de "Lido agora · offline" para "Lido agora", considerando que a consulta do produto pode ser realizada tanto localmente quanto por meio de uma conexão com a internet.
- Remoção da informação referente ao peso do produto no subtítulo, mantendo apenas a marca, uma vez que essa informação não está disponível nos dados utilizados pela aplicação.
- Essas adequações foram realizadas para garantir que as informações exibidas correspondam aos dados efetivamente disponíveis.

### 2.7. Tela de resultado — Novos estados do semáforo

Além dos quatro estados originalmente definidos no protótipo do Figma, foram implementados dois novos estados de atenção, representados pela cor amarela:

- **Sem ingredientes na base:** apresentado quando o produto é encontrado, mas não possui uma lista de ingredientes disponível para análise.
- **Perfil sem restrições:** apresentado quando o usuário não possui restrições alimentares cadastradas. Nesse cenário, é disponibilizado o botão "Montar perfil", direcionando o usuário à configuração do perfil.

Também foi implementado um painel para a funcionalidade "Ver ingredientes", permitindo a visualização do texto correspondente à lista de ingredientes do produto.

Essas alterações não estavam previstas no Figma e foram implementadas para contemplar cenários adicionais de utilização, evitar interpretações equivocadas dos resultados e fornecer maior transparência ao usuário.

## 3. Considerações finais

As alterações realizadas tiveram como objetivo preservar a identidade visual e a proposta original do protótipo, complementando-o com funcionalidades, validações e tratamentos de cenários identificados durante o desenvolvimento.

As adaptações foram motivadas principalmente pelos seguintes fatores:

- Melhoria da experiência do usuário (UX);
- Consistência e integridade dos dados;
- Tratamento de cenários não previstos no protótipo;
- Limitações das informações disponibilizadas por fontes externas;
- Necessidades técnicas de integração;
- Clareza e transparência na apresentação dos resultados;
- Prevenção de interpretações incorretas das análises de restrições alimentares.

Dessa forma, as alterações representam uma evolução funcional do protótipo original, buscando proporcionar uma aplicação mais consistente, intuitiva e adequada aos cenários reais de utilização.