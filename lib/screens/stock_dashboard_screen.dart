
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class StockDashboardScreen extends StatelessWidget {
  const StockDashboardScreen({super.key});

  static const Color navy = Color(0xFF0B2C5D);

  String _capacityName(String documentId, Map<String, dynamic> data) {
    final capacity = data['capacity_ah'];

    if (capacity != null) {
      return '$capacity Ah';
    }

    return documentId.replaceAll('_', ' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'BATTERY STOCK',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('battery_stock')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: navy),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('Stock load error: ${snapshot.error}'),
              );
            }

            final documents = snapshot.data?.docs ?? [];

            if (documents.isEmpty) {
              return const Center(
                child: Text('No battery stock found in Firebase.'),
              );
            }

            int totalStock = 0;

            for (final doc in documents) {
              final quantity = doc.data()['available_stock'];
              totalStock += quantity is num ? quantity.toInt() : 0;
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final cardHeight =
                (constraints.maxHeight * 0.22)
                    .clamp(125.0, 165.0)
                    .toDouble();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    // Total stock card
                    Container(
                      height: cardHeight,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Total Available Batteries',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$totalStock',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            'Units in stock',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Capacity-wise Stock',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),

                    const SizedBox(height: 12),

                    ...documents.map((doc) {
                      final data = doc.data();

                      final quantityValue = data['available_stock'];
                      final quantity = quantityValue is num
                          ? quantityValue.toInt()
                          : 0;

                      final lowLimitValue = data['low_stock_limit'];
                      final lowLimit = lowLimitValue is num
                          ? lowLimitValue.toInt()
                          : 3;

                      final isLowStock = quantity <= lowLimit;

                      return Card(
                        elevation: 1,
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF0F8),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.battery_charging_full,
                              color: navy,
                            ),
                          ),
                          title: Text(
                            _capacityName(doc.id, data),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          subtitle: Text(
                            isLowStock ? 'Low Stock' : 'Available',
                            style: TextStyle(
                              color: isLowStock
                                  ? Colors.red
                                  : Colors.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          trailing: Text(
                            '$quantity',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: isLowStock ? Colors.red : navy,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
