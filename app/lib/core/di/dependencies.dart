import '../../features/allergen_check/data/repositories/allergen_repository_impl.dart';
import '../../features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import '../../features/allergen_check/domain/usecases/check_product_allergens.dart';
import '../../features/product/data/datasources/local/product_local_datasource.dart';
import '../../features/product/data/datasources/remote/open_food_facts_datasource.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/profile/data/datasources/local/profile_local_datasource.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';

abstract final class Dependencies {
  static final CheckBarcodeAllergens checkBarcodeAllergens =
      CheckBarcodeAllergens(
        ProductRepositoryImpl(
          ProductLocalDataSource(),
          OpenFoodFactsDataSource(),
        ),
        CheckProductAllergens(
          ProfileRepositoryImpl(ProfileLocalDataSource()),
          AllergenRepositoryImpl(),
        ),
      );
}
