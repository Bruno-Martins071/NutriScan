import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../domain/entities/product.dart';
import '../../models/product_model.dart';
import 'shared_product_datasource.dart';

class FirestoreProductDataSource implements SharedProductDataSource {
  static const String _collection = 'products';
  // RNF07: consultada depois do Open Food Facts, com a pessoa esperando.
  static const Duration _timeout = Duration(seconds: 3);

  CollectionReference<Map<String, dynamic>> get _products =>
      FirebaseFirestore.instance.collection(_collection);

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final snapshot = await _products.doc(barcode).get().timeout(_timeout);
    final data = snapshot.data();
    return data == null ? null : ProductModel.fromFirestore(barcode, data);
  }

  @override
  Future<void> save(Product product, {required String contributorId}) async {
    try {
      await _products.doc(product.barcode).set({
        ...ProductModel.toFirestore(product),
        'contributorId': contributorId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      // firestore.rules: só quem criou o registro pode alterá-lo.
      if (error.code == 'permission-denied') {
        throw SharedProductLocked(product.barcode);
      }
      rethrow;
    }
  }
}
