# Diagrama de casos de uso — NutriScan

## Objetivo

Este documento representa os casos de uso efetivamente disponíveis na versão atual do aplicativo. O usuário utiliza o scanner, mantém seu perfil de restrições, consulta resultados e administra o histórico. Open Food Facts e Firebase aparecem como sistemas externos.

```mermaid
flowchart LR
    U[Usuário]
    OFF[Open Food Facts]
    FB[Firebase Authentication / Firestore]

    subgraph NS[NutriScan]
        UC1((Configurar perfil))
        UC2((Selecionar alergias e intolerâncias))
        UC3((Ler código de barras))
        UC4((Consultar produto))
        UC5((Analisar alergênicos))
        UC6((Exibir semáforo de segurança))
        UC7((Visualizar ingredientes e motivos))
        UC8((Cadastrar ingredientes ausentes))
        UC9((Consultar histórico))
        UC10((Excluir leitura do histórico))
        UC11((Desfazer exclusão))
        UC12((Autenticar anonimamente))
        UC13((Sincronizar conta e contribuição))
    end

    U --> UC1
    U --> UC2
    U --> UC3
    U --> UC7
    U --> UC8
    U --> UC9
    U --> UC10
    U --> UC11
    UC1 -. inclui .-> UC2
    UC3 -. inclui .-> UC4
    UC4 -. inclui .-> UC5
    UC5 -. inclui .-> UC6
    UC4 --> OFF
    UC4 --> FB
    UC8 -. inclui .-> UC5
    UC8 -. inclui .-> UC12
    UC12 --> FB
    UC1 -. pode disparar .-> UC13
    UC8 -. pode disparar .-> UC13
    UC13 --> FB
```

## Especificação resumida

| Caso de uso | Pré-condição | Fluxo principal | Alternativas e regras | Resultado |
|---|---|---|---|---|
| Configurar perfil | Aplicativo aberto | Informar nome/e-mail, selecionar restrições, decidir sobre traços e salvar | Restrições repetidas não são duplicadas; alergias ficam no aparelho | Perfil salvo em SQLite e identificação enviada ao Firestore quando possível |
| Ler código de barras | Permissão de câmera concedida | Apontar a câmera; o app identifica o código automaticamente | É possível alternar a câmera; leituras simultâneas são bloqueadas | Código encaminhado à consulta |
| Consultar produto | Código válido | Consultar cache local; se necessário e online, consultar Open Food Facts e depois Firestore | Sem internet, usar cache; falhas remotas não encerram o app | Produto encontrado ou resposta inconclusiva |
| Analisar alergênicos | Produto e perfil disponíveis | Cruzar ingredientes/tags com as restrições do perfil | Produto ausente, dados incompletos ou perfil vazio nunca geram verde | Resultado seguro, traços, contém alergênico, dados insuficientes ou sem restrições |
| Cadastrar ingredientes ausentes | Produto sem dados suficientes | Digitar nome e ingredientes; analisar imediatamente | Campos são normalizados; contribuição fica pendente até haver conexão/autenticação | Produto salvo localmente e depois compartilhado |
| Consultar histórico | Existir ou não histórico local | Listar leituras da mais recente para a mais antiga, agrupadas por data | Estado vazio e falha de carregamento possuem mensagens próprias | Histórico exibido |
| Excluir leitura | Registro existente | Deslizar o item para apagar | A ação pode ser desfeita pelo aviso inferior | Registro removido ou restaurado no SQLite |

## Regras de negócio atualizadas

1. A análise principal deve continuar disponível sem internet quando o produto estiver no cache local.
2. A classificação verde somente é apresentada quando os dados são suficientes e nenhum termo ou tag associado às restrições é encontrado.
3. Declarações de traços geram atenção; presença direta de alergênico gera perigo.
4. Produto ausente, ingredientes incompletos ou perfil sem restrições produzem resposta conservadora, nunca verde.
5. As alergias e o histórico permanecem apenas no aparelho. O Firestore recebe nome/e-mail da conta e produtos contribuídos.
6. A autenticação Firebase é anônima e automática; a implementação atual não possui tela de login por senha.

