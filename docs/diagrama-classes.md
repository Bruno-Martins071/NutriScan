# Diagrama de classes e modelo de domínio — NutriScan

O projeto utiliza organização *feature-based* em três camadas: apresentação, domínio e dados. O diagrama destaca as classes responsáveis pelas regras centrais e omite widgets puramente visuais para preservar a legibilidade.

```mermaid
classDiagram
    class UserProfile {
      +int? id
      +String name
      +String email
      +int avatarColorIndex
      +bool warnAboutTraces
      +List~Allergy~ allergies
      +initial String
      +restrictionsLabel() String
      +copyWith() UserProfile
    }
    class Allergy {
      +int? id
      +String? code
      +String name
      +bool isCustom
    }
    class Product {
      +String barcode
      +String name
      +String brand
      +String ingredientsText
      +List~String~ allergenTags
      +List~String~ traceTags
    }
    class HistoryEntry {
      +int? id
      +String productName
      +String brand
      +HistoryVerdict verdict
      +DateTime scannedAt
      +String? barcode
      +copyWith() HistoryEntry
    }
    class AllergenCheckResult {
      +AllergenCheckStatus status
      +List~AllergenAlert~ alerts
    }
    class AllergenAlert {
      +Allergy allergy
      +List~String~ matchedTerms
      +bool isTrace
    }
    class ProfileRepository {
      <<interface>>
      +getProfile()
      +saveProfile(profile)
      +getDefaultAllergies()
      +getRestrictionSuggestions()
    }
    class ProductRepository {
      <<interface>>
      +findByBarcode(barcode)
      +contribute(product)
      +syncContributions()
    }
    class HistoryRepository {
      <<interface>>
      +getEntries()
      +addEntry(entry)
      +deleteEntry(id)
      +restoreEntry(entry)
    }
    class AccountRepository {
      <<interface>>
      +signIn()
      +saveAccount(name, email)
    }
    class CheckBarcodeAllergens {
      +call(barcode) BarcodeCheck
    }
    class CheckProductAllergens {
      +call(product) AllergenCheckResult
    }
    class ContributeProductIngredients {
      +call(barcode, name, brand, ingredientsText)
    }
    class RecordScan {
      +call(product, result)
    }
    class ProfileController
    class HistoryController

    UserProfile "1" *-- "0..*" Allergy
    AllergenCheckResult "1" *-- "0..*" AllergenAlert
    AllergenAlert "*" --> "1" Allergy
    CheckBarcodeAllergens --> ProductRepository
    CheckBarcodeAllergens --> CheckProductAllergens
    CheckBarcodeAllergens --> RecordScan
    CheckProductAllergens --> ProfileRepository
    ContributeProductIngredients --> ProductRepository
    ContributeProductIngredients --> CheckBarcodeAllergens
    RecordScan --> HistoryRepository
    ProfileController --> ProfileRepository
    HistoryController --> HistoryRepository
    ProfileRepository ..> UserProfile
    ProductRepository ..> Product
    HistoryRepository ..> HistoryEntry
```

## Responsabilidades das entidades

| Entidade | Responsabilidade |
|---|---|
| `UserProfile` | Representar identidade local, preferência sobre traços e restrições selecionadas |
| `Allergy` | Representar uma alergia padrão ou restrição personalizada |
| `Product` | Unificar produto vindo do SQLite, Open Food Facts ou Firestore |
| `AllergenCheckResult` | Representar o estado final do semáforo e os alertas encontrados |
| `AllergenAlert` | Relacionar uma restrição aos termos encontrados e indicar se são traços |
| `HistoryEntry` | Preservar um resumo da leitura realizada e sua classificação |

## Relações com a persistência

- `UserProfile` e `Allergy` são persistidos nas tabelas SQLite `users`, `allergies` e `user_allergies`.
- `Product` é armazenado no cache SQLite `products` e mapeado para a coleção Firestore `products` quando é uma contribuição.
- `HistoryEntry` é persistido somente na tabela SQLite `history`.
- A identificação de `UserProfile` (`name` e `email`) também é sincronizada com `users/{uid}` no Firestore.

