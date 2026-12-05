import 'package:cloud_firestore/cloud_firestore.dart';

class ProductPriceService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // FETCH BASE PRICES FROM FIREBASE
  Future<Map<String, double>> fetchBasePrices() async {
    final snapshot =
    await _firestore.collection('products').get();

    final Map<String, double> prices = {};

    for (final document in snapshot.docs) {
      final data = document.data();
      final value = data['basePrice'];

      if (value is num) {
        prices[document.id.trim().toUpperCase()] =
            value.toDouble();
      } else {
        throw Exception(
          'Invalid basePrice in document: ${document.id}',
        );
      }
    }

    return prices;
  }

  // FETCH ADVANCE AMOUNT FROM FIREBASE
  Future<double> fetchAdvancePerBattery() async {
    final document = await _firestore
        .collection('advance')
        .doc('payment')
        .get();

    if (!document.exists) {
      throw Exception(
        'Advance configuration not found in Firebase.',
      );
    }

    final data = document.data();
    final value = data?['advancePerBattery'];

    if (value is num) {
      return value.toDouble();
    }

    throw Exception(
      'Invalid advancePerBattery value in Firebase.',
    );
  }
}