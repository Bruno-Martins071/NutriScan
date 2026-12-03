# Escopo, EAP e planejamento em sprints

## Escopo do projeto

### Produto

Aplicativo móvel Flutter para ajudar pessoas com alergias e intolerâncias alimentares a analisar produtos por código de barras. O NutriScan cruza o rótulo com o perfil local e apresenta um semáforo conservador: seguro, atenção ou contém alergênico.

### Entregas incluídas

- Scanner de código de barras com câmera traseira/frontal.
- Perfil local com alergias padrão e restrições personalizadas.
- Identificação de conta por Firebase Authentication anônima e Firestore.
- Consulta ao Open Food Facts, catálogo colaborativo no Firestore e cache SQLite.
- Motor local de análise de ingredientes, alergênicos e traços.
- Semáforo com justificativas e acesso aos ingredientes.
- Cadastro manual quando faltarem ingredientes.
- Histórico local com exclusão e opção de desfazer.
- Funcionamento degradado/offline e tratamento conservador de dados insuficientes.
- Testes de domínio, dados e widgets.

### Fora do escopo da versão atual

- Login com e-mail e senha, recuperação de senha ou múltiplas contas visíveis.
- Painel administrativo e exclusão de produtos do Firestore.
- Sincronização do histórico e das alergias entre aparelhos.
- Diagnóstico médico ou garantia absoluta de ausência de contaminação.
- Leitura OCR de todo o rótulo.

### Critérios de aceite

1. O app inicia e apresenta o scanner.
2. O perfil é criado/editado e recuperado após reiniciar o app.
3. Um código conhecido é consultado e analisado de acordo com as restrições.
4. Dados insuficientes nunca produzem resultado verde.
5. Produtos digitados são utilizáveis offline e ficam pendentes para sincronização.
6. Cada análise gera registro consultável e removível no histórico.
7. As regras do Firestore impedem escrita não autenticada e alteração de dados de outro usuário.

## Estrutura Analítica do Projeto (EAP)

```mermaid
mindmap
  root((NutriScan))
    Gestão e documentação
      Escopo e requisitos
      Personas e pesquisa
      Diagramas técnicos
      README e CHANGELOG
    UX/UI
      Protótipo de baixa fidelidade
      Protótipo de alta fidelidade
      Tema e componentes
      Fluxos e acessibilidade
    Aplicativo Flutter
      Home e scanner
      Perfil
      Resultado e semáforo
      Histórico
    Domínio
      Modelos
      Motor de alergênicos
      Regras conservadoras
      Casos de uso
    Dados e integrações
      SQLite
      Open Food Facts
      Firebase Auth
      Cloud Firestore
      Cache e sincronização
    Qualidade
      Testes unitários
      Testes de widgets
      Análise estática
      Build Android
```

## Planejamento e execução em sprints

O quadro abaixo foi reconstruído a partir dos artefatos e do histórico de commits do repositório.

| Sprint | Período de referência | Objetivo | Principais entregas | Situação |
|---|---|---|---|---|
| 1 — Descoberta | setembro/2026 | Entender problema e público | Estudo de caso, pesquisa, benchmark e personas | Concluída |
| 2 — Requisitos e UX | setembro/2026 | Definir solução e experiência | RF/RNF, CRUD, priorização, protótipos e justificativas | Concluída |
| 3 — Base Flutter | 05–06/11/2026 | Criar estrutura executável e scanner | Projeto Flutter, arquitetura por features, Home, câmera, conectividade e troca de câmera | Concluída |
| 4 — Perfil e histórico | 10–26/11/2026 | Persistir dados essenciais no aparelho | Modelos, SQLite do perfil, tela de perfil, histórico local, exclusão e desfazer | Concluída |
| 5 — Motor e integrações | 23–30/11/2026 | Realizar a análise completa | Open Food Facts, motor alergênico, Firebase Auth/Firestore, cache e colaboração | Concluída |
| 6 — Resultados e qualidade | 01–02/12/2026 | Fechar o fluxo e estabilizar | Telas de resultado, entrada manual, testes e correções de classificação/cache | Concluída |
| 7 — Entrega técnica | 03/12/2026 | Consolidar evidências da atividade | Diagramas, modelagem, mapeamento, fluxo, planejamento, README e CHANGELOG | Concluída |

## Riscos e respostas

| Risco | Impacto | Tratamento aplicado |
|---|---|---|
| Falta de internet no supermercado | Consulta indisponível | Cache SQLite e resposta local conservadora |
| Dados externos incompletos | Falso resultado seguro | Nunca classificar como verde sem evidência suficiente |
| Termos diferentes para o mesmo alergênico | Falha de detecção | Normalização, aliases, tags e vocabulário local |
| Falha do Firebase | Perda da contribuição | Fila local com `pending_share` e sincronização posterior |
| Dados pessoais sensíveis | Exposição | Restrições e histórico mantidos localmente; regras por `uid` no Firestore |

