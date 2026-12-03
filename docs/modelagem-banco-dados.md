# Modelagem dos bancos de dados — NutriScan

## Visão geral

O aplicativo usa persistência híbrida:

| Tecnologia | Dados | Motivo |
|---|---|---|
| SQLite | Perfil completo, alergias, histórico e cache de produtos | Uso offline, privacidade e rapidez |
| Cloud Firestore | Identificação da conta e catálogo colaborativo | Compartilhamento entre instalações e controle por autenticação |
| Firebase Authentication | Usuário anônimo (`uid`) | Autorizar gravações sem exigir senha |
| Open Food Facts | Consulta externa de produtos | Ampliar o catálogo sem manter toda a base no aplicativo |

## Estrutura do Firestore

```text
firestore
├── users
│   └── {uid}
│       ├── name: string
│       ├── email: string
│       └── updatedAt: timestamp
└── products
    └── {barcode}
        ├── barcode: string
        ├── name: string
        ├── brand: string
        ├── ingredientsText: string
        ├── allergenTags: array<string>
        ├── traceTags: array<string>
        ├── contributorId: string
        └── updatedAt: timestamp
```

Exemplo de `users/{uid}`:

```json
{
  "name": "Roberto Nunes",
  "email": "roberto@email.com",
  "updatedAt": "server timestamp"
}
```

Exemplo de `products/7891234567890`:

```json
{
  "barcode": "7891234567890",
  "name": "Biscoito de chocolate",
  "brand": "Exemplo",
  "ingredientsText": "Farinha de trigo, açúcar e leite",
  "allergenTags": [],
  "traceTags": [],
  "contributorId": "uid-anonimo-do-usuario",
  "updatedAt": "server timestamp"
}
```

### Segurança do Firestore

- `users/{uid}` só pode ser lido ou alterado pelo usuário autenticado com o mesmo `uid`.
- `products/{barcode}` possui leitura pública.
- Criação e atualização de produto exigem autenticação, correspondência entre `contributorId` e o `uid`, código de barras igual ao ID do documento e ingredientes entre 1 e 5.000 caracteres.
- Exclusão de produtos é bloqueada.

## Estrutura local SQLite

```mermaid
erDiagram
    USERS ||--o{ USER_ALLERGIES : possui
    ALLERGIES ||--o{ USER_ALLERGIES : selecionada_em

    USERS {
      integer id PK
      text name
      text email
      integer account_synced
      integer avatar_color
      integer warn_about_traces
      text created_at
      text updated_at
    }
    ALLERGIES {
      integer id PK
      text code UK
      text name
      integer is_custom
    }
    USER_ALLERGIES {
      integer user_id PK,FK
      integer allergy_id PK,FK
    }
    PRODUCTS {
      text barcode PK
      text name
      text brand
      text ingredients_text
      text allergen_tags
      text trace_tags
      integer pending_share
      text updated_at
    }
    HISTORY {
      integer id PK
      text product_name
      text brand
      text verdict
      text barcode
      text scanned_at
    }
```

As tabelas estão distribuídas em três arquivos físicos: `nutriscan_profile.db`, `nutriscan_products.db` e `nutriscan_history.db`. O histórico não possui chave estrangeira para o cache porque guarda um retrato da leitura, permitindo que continue legível mesmo se o cache mudar.

## Estratégia de consulta e sincronização

1. Consultar o produto no cache local.
2. Se o cache possuir ingredientes e tiver menos de um dia, utilizá-lo.
3. Sem conexão, retornar o dado local existente.
4. Online, consultar primeiro o Open Food Facts.
5. Se os dados oficiais forem insuficientes, consultar o Firestore colaborativo.
6. Combinar dados quando necessário e atualizar o cache.
7. Ingredientes digitados são gravados localmente com `pending_share = 1` e enviados ao Firestore quando autenticação e rede estiverem disponíveis.

