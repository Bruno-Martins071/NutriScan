# Fluxo de navegação — NutriScan

Este documento relaciona as telas fornecidas pela equipe com o fluxo do aplicativo. As marcações circulares visíveis nas capturas são indicadores de toque do dispositivo usado no teste e não fazem parte da interface do NutriScan.

## Diagrama visual com as telas

![Diagrama visual do fluxo de telas do NutriScan](images/fluxo-navegacao/diagrama-fluxo-telas.png)

No diagrama, as setas verdes representam as navegações implementadas. As setas amarelas tracejadas representam o fluxo visual entre Histórico e Resultado, que aparece nas capturas, mas ainda não está conectado no código.

## Fluxo geral das telas

```mermaid
flowchart TD
    A[1. Home / Scanner] -->|Tocar em Perfil| B[2. Perfil]
    B -->|Salvar perfil| A
    A -->|Tocar em Histórico| C[3. Histórico]
    C -->|Voltar| A
    C -.->|Tocar em uma leitura — fluxo projetado| H[8. Resultado vindo do histórico]
    H -.->|Voltar ao histórico| C

    A -->|Código detectado| D{Consultar produto e analisar}
    D -->|Produto seguro| E[4. Resultado verde]
    D -->|Contém alergênico| F[5. Resultado vermelho]
    D -->|Dados insuficientes| G[6. Resultado amarelo / inconclusivo]

    E -->|Ver ingredientes| I[7. Ingredientes]
    F -->|Ver ingredientes| I
    I -->|Voltar| E
    I -->|Voltar| F
    G -->|Revisar ingredientes| J[Formulário de ingredientes]
    J -->|Reanalisar| D

    E -->|Ler outro produto| A
    F -->|Ler outro produto| A
    G -->|Ler outro produto| A
```

As setas contínuas representam o fluxo implementado. As setas tracejadas representam a abertura do resultado pelo Histórico mostrada nas imagens, mas que ainda precisa ser ligada no código atual.

## 1. Tela inicial — Scanner

<p align="center">
  <img src="images/fluxo-navegacao/01-home-scanner.jpeg" alt="Tela inicial com scanner" width="300">
</p>

É a tela inicial do aplicativo. A câmera começa a leitura automaticamente. A partir dela, o usuário pode:

- apontar para um código de barras e seguir para um dos resultados;
- abrir o Perfil;
- abrir o Histórico;
- alternar a câmera;
- usar a entrada manual quando o código não for lido.

> No código atual, o botão visual “Digitar ingredientes” da Home ainda não recebeu uma ação. A entrada manual funciona quando o resultado informa que o produto não possui dados suficientes.

## 2. Tela de Perfil

<p align="center">
  <img src="images/fluxo-navegacao/02-perfil.jpeg" alt="Tela de perfil e restrições" width="300">
</p>

O usuário informa nome/e-mail, seleciona alergias e intolerâncias e pode adicionar uma restrição personalizada. Ao tocar em **Salvar perfil**, os dados sensíveis ficam no aparelho e o fluxo retorna à Home. Nome e e-mail podem ser sincronizados com a conta anônima do Firebase.

## 3. Tela de Histórico

<p align="center">
  <img src="images/fluxo-navegacao/03-historico.jpeg" alt="Tela de histórico de leituras" width="300">
</p>

Exibe as leituras salvas localmente, agrupadas por data e identificadas como seguro, atenção ou contém alergênico. O fluxo implementado permite deslizar um item para apagar e desfazer a exclusão.

A imagem também propõe tocar em uma leitura para abrir o resultado histórico. O componente visual aceita essa ação, mas a `HistoryPage` atual ainda não fornece o evento de toque; portanto, essa navegação permanece pendente.

## 4. Resultado seguro — Verde

<p align="center">
  <img src="images/fluxo-navegacao/04-resultado-seguro.jpeg" alt="Resultado verde, produto seguro" width="300">
</p>

É apresentado quando os dados são suficientes e nenhum alergênico relacionado ao perfil foi identificado. O usuário pode abrir os ingredientes ou tocar em **Ler outro produto** para voltar ao scanner.

## 5. Resultado com alergênico — Vermelho

<p align="center">
  <img src="images/fluxo-navegacao/05-resultado-alergenico.jpeg" alt="Resultado vermelho, contém alergênico" width="300">
</p>

É apresentado quando um ingrediente ou tag corresponde a uma restrição do perfil. A tela explica o motivo da cor, permite consultar os ingredientes e oferece retorno imediato ao scanner.

## 6. Resultado inconclusivo — Amarelo

<p align="center">
  <img src="images/fluxo-navegacao/06-resultado-inconclusivo.jpeg" alt="Resultado amarelo, dados inconclusivos" width="300">
</p>

É apresentado quando o NutriScan não possui informações suficientes para confirmar a segurança. O aplicativo nunca mostra verde nesse caso. O usuário pode revisar/digitar os ingredientes e solicitar uma nova análise ou voltar ao scanner.

## 7. Visualização dos ingredientes

<p align="center">
  <img src="images/fluxo-navegacao/07-ingredientes.jpeg" alt="Detalhamento dos ingredientes" width="300">
</p>

A tela enviada detalha os ingredientes e diferencia itens relacionados ao perfil, traços e componentes fora das restrições. No código atual, **Ver ingredientes** abre um painel inferior com o texto integral do rótulo, e não esta página completa. Assim, esta imagem representa a evolução visual planejada para o detalhamento.

## 8. Resultado aberto pelo Histórico

<p align="center">
  <img src="images/fluxo-navegacao/08-resultado-historico.jpeg" alt="Resultado acessado pelo histórico" width="300">
</p>

Esta variação apresenta o horário da leitura e o botão **Voltar ao histórico**. Ela demonstra o fluxo esperado `Histórico → Resultado → Histórico`, mas esse encadeamento ainda não está conectado na implementação atual.

## Matriz de navegação

| Origem | Ação | Destino | Estado no código |
|---|---|---|---|
| Home | Tocar em Perfil | Perfil | Implementado |
| Perfil | Salvar perfil | Home | Implementado |
| Home | Tocar em Histórico | Histórico | Implementado |
| Histórico | Voltar | Home | Implementado |
| Histórico | Deslizar leitura | Excluir/Desfazer | Implementado |
| Histórico | Tocar em leitura | Resultado histórico | Pendente |
| Home | Detectar código | Resultado verde, amarelo ou vermelho | Implementado |
| Resultado verde/vermelho | Ver ingredientes | Painel de ingredientes | Implementado como painel inferior |
| Resultado inconclusivo | Digitar/revisar ingredientes | Formulário e nova análise | Implementado |
| Resultado | Ler outro produto | Home/Scanner | Implementado |
| Home | Digitar ingredientes | Formulário manual | Pendente na Home |

## Correspondência com as rotas

| Tela | Navegação usada |
|---|---|
| Home | Rota `/` |
| Perfil | Rota `/profile` |
| Histórico | Rota `/history` |
| Resultado | `MaterialPageRoute` criado após a leitura |
| Identidade, ingredientes e entrada manual | Painéis `BottomSheet` |

