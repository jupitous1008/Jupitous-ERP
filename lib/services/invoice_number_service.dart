
import 'package:cloud_firestore/cloud_firestore.dart';

class InvoiceNumberService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String getFinancialYear([DateTime? date]) {
    final now = date ?? DateTime.now();

    final startYear = now.month >= 4
        ? now.year
        : now.year - 1;

    final endYear = startYear + 1;

    return '${startYear.toString().substring(2)}-'
        '${endYear.toString().substring(2)}';
  }

  Future<String> generateNextInvoiceNumber([DateTime? date]) async {
    final financialYear = getFinancialYear(date);

    final counterRef = _firestore
        .collection('invoice_counters')
        .doc(financialYear);

    return await _firestore.runTransaction<String>((transaction) async {
      final snapshot = await transaction.get(counterRef);
      final data = snapshot.data();

      final String prefix =
      (data?['prefix'] ?? 'JP/$financialYear/IN/')
          .toString()
          .trim();

      if (prefix.isEmpty) {
        throw Exception('Invoice prefix is empty.');
      }

      final int lastNumber = snapshot.exists
          ? int.tryParse(data?['lastNumber']?.toString() ?? '') ?? 1000
          : 1000;

      final int nextNumber = lastNumber + 1;

      transaction.set(
        counterRef,
        {
          'financialYear': financialYear,
          'prefix': prefix,
          'lastNumber': nextNumber,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return '$prefix$nextNumber';
    });
  }
}
