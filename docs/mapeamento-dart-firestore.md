# Mapeamento dos modelos Dart para o Firestore

## Conta do usuário

O domínio mantém um `UserProfile` completo, mas somente os dados de identificação são enviados para `users/{uid}`. Alergias, cor do avatar e preferência sobre traços permanecem no SQLite.

| Dart (`UserProfile`) | Firestore `users/{uid}` | Conversão |
|---|---|---|
| `name: String` | `name: string` | Texto sem alteração estrutural |
| `email: String` | `email: string` | Texto sem alteração estrutural |
| — | `updatedAt: timestamp` | Gerado por `FieldValue.serverTimestamp()` |
| `id`, `avatarColorIndex`, `warnAboutTraces`, `allergies` | Não enviados | Persistidos apenas localmente |

Fluxo: `ProfileController` → `ProfileRepositoryImpl` → `AccountRepositoryImpl` → `FirebaseAccountDataSource` → `users/{uid}`.

## Produto colaborativo

| Dart (`Product`) | Firestore `products/{barcode}` | Conversão |
|---|---|---|
| `barcode: String` | ID do documento e `barcode: string` | O código identifica unicamente o documento |
| `name: String` | `name: string` | Direta |
| `brand: String` | `brand: string` | Direta |
| `ingredientsText: String` | `ingredientsText: string` | Direta |
| `allergenTags: List<String>` | `allergenTags: array<string>` | Lista nativa |
| `traceTags: List<String>` | `traceTags: array<string>` | Lista nativa |
| — | `contributorId: string` | `uid` retornado pelo Authentication |
| — | `updatedAt: timestamp` | Horário do servidor |

O mapeamento de leitura é realizado por `ProductModel.fromFirestore`; a escrita usa `ProductModel.toFirestore`, complementada por `FirestoreProductDataSource` com os campos de auditoria.

```mermaid
sequenceDiagram
    participant UI as Tela de resultado
    participant UC as ContributeProductIngredients
    participant PR as ProductRepositoryImpl
    participant SQL as SQLite
    participant AUTH as Firebase Auth
    participant FS as Firestore

    UI->>UC: nome + ingredientes + código
    UC->>PR: contribute(Product)
    PR->>SQL: save(pendingShare = true)
    PR-->>UI: análise local imediata
    PR->>AUTH: signInAnonymously()
    AUTH-->>PR: uid
    PR->>FS: set products/{barcode}
    FS-->>PR: confirmação
    PR->>SQL: markShared(pendingShare = false)
```

## Diferença entre documento Firestore e JSON

Os exemplos em JSON são apenas uma representação didática. Um documento Firestore é um mapa tipado que aceita `string`, `number`, `boolean`, `timestamp`, `array`, `map`, referência e `null`. Nesta implementação não existem subcoleções: `users` e `products` são duas coleções de nível raiz.

