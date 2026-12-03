# Documentação de Uso de Inteligência Artificial (IA)

## 1. Objetivo

Este documento tem como objetivo registrar a utilização de ferramentas de Inteligência Artificial (IA) durante o desenvolvimento do projeto, descrevendo suas aplicações, as dificuldades encontradas, as soluções adotadas e os principais prompts utilizados.

A IA foi utilizada como ferramenta de apoio ao desenvolvimento, à revisão e à melhoria da qualidade do software, mantendo a validação humana das soluções propostas.

IA's utilizadas:
- ChatGPT (OpenAI)
- Claude (Anthropic)

## 2. Aplicações da Inteligência Artificial

### 2.1. Testes unitários e de integração

A IA foi utilizada para aperfeiçoar os testes unitários e de integração, auxiliando na geração de mocks e na simulação de respostas de APIs externas. Essa abordagem permitiu apoiar a construção de cenários de teste e a validação do comportamento das funcionalidades do projeto.

### 2.2. Qualidade e padronização do código

A IA foi utilizada para analisar os padrões de código adotados no projeto e sugerir melhorias relacionadas à legibilidade, à organização e à manutenibilidade do software, tais como:

- Refatoração de funções;
- Extração de métodos;
- Simplificação de regras e estruturas lógicas;
- Padronização do código;
- Identificação de possíveis falhas e vulnerabilidades de segurança.

### 2.3. Interface do usuário (UI)

A IA auxiliou na revisão dos componentes visuais da aplicação, sugerindo melhorias relacionadas à consistência da interface, incluindo:

- Padronização de cores e tipografia;
- Adequação de espaçamentos e alinhamentos;
- Verificação da conformidade das telas implementadas com os protótipos desenvolvidos no Figma.

### 2.4. Documentação do projeto

A IA foi utilizada como ferramenta de apoio à revisão da documentação do projeto, com o objetivo de melhorar a clareza, a organização e a consistência das informações apresentadas.

### 2.5. Integração com o Open Food Facts

A IA auxiliou no processo de integração com o Open Food Facts, especialmente na geração da base de dados do projeto a partir das informações disponibilizadas pela plataforma e na elaboração de mocks das respostas da API para os testes unitários e de integração.

## 3. Dificuldades encontradas e soluções adotadas

### 3.1. Limitação de contexto do projeto

Uma das principais dificuldades encontradas durante a utilização da IA foi a limitação de contexto. Sem acesso integral ao projeto, a ferramenta nem sempre conseguia compreender adequadamente a arquitetura, a finalidade das funções e os requisitos das funcionalidades implementadas.

Em determinados momentos, essa limitação resultou na geração de códigos que não atendiam integralmente aos requisitos do projeto.

**Solução adotada:** foram fornecidos à IA os arquivos necessários e informações complementares sobre o contexto das funcionalidades, permitindo que as respostas fossem mais assertivas e alinhadas às necessidades do projeto. As sugestões geradas foram submetidas à revisão humana antes de sua incorporação ao código.

### 3.2. Interpretação dos dados do Open Food Facts

Durante a integração com o Open Food Facts, foram identificadas inconsistências na interpretação dos campos retornados pela API. Essas inconsistências comprometeram o mapeamento das informações necessárias para a construção da tela de resposta da aplicação.

**Solução adotada:** o mapeamento dos campos foi revisado e ajustado manualmente de acordo com os requisitos da funcionalidade. Posteriormente, foram realizados testes com diferentes produtos para verificar a correta interpretação e apresentação das informações.

## 4. Principais prompts utilizados

Os prompts abaixo representam algumas das instruções utilizadas durante o desenvolvimento do projeto, com ajustes de redação para maior clareza e precisão.

| Finalidade | Prompt |
| --- | --- |
| Testes automatizados | Gerar mocks das respostas da API do Open Food Facts para utilização em testes unitários e de integração. |
| Base de dados | Gerar a base de dados do projeto a partir das informações disponibilizadas pelo Open Food Facts. |
| Fidelidade ao protótipo | Verifique se a implementação das telas está de acordo com os protótipos desenvolvidos no Figma. |
| Padronização visual | Identifique possíveis melhorias na padronização de cores, tipografia, espaçamentos e alinhamentos dos componentes da interface. |
| Qualidade do código | Analise o código e sugira possíveis melhorias por meio da refatoração de funções, extração de métodos e simplificação da lógica. |
| Segurança | Analise o código para identificar possíveis falhas e vulnerabilidades de segurança e sugira medidas de correção. |

## 5. Considerações finais

A utilização da Inteligência Artificial contribuiu para a melhoria da qualidade do código, o aprimoramento dos testes, a revisão da documentação, a padronização da interface e o desenvolvimento da integração com serviços externos.

Entretanto, as dificuldades encontradas demonstraram que a eficiência da ferramenta está diretamente relacionada à qualidade e à quantidade de contexto fornecido. A revisão humana e a realização de testes são essenciais para garantir que as soluções sugeridas estejam alinhadas aos requisitos e às regras de negócio do projeto.

Dessa forma, a IA foi empregada como ferramenta complementar ao processo de desenvolvimento, sem substituir a análise crítica, a tomada de decisões técnicas e a responsabilidade dos desenvolvedores pela qualidade do software.
