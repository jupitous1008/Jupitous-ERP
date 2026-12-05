
import 'package:flutter/material.dart';

import 'generate_invoice_screen.dart';
import 'invoice/customer_details_screen.dart';
import '../../models/customer_details.dart';

class InvoiceProductSummaryScreen extends StatelessWidget {
  final List<Map<String, dynamic>> scannedItems;

  const InvoiceProductSummaryScreen({
    super.key,
    required this.scannedItems,
  });

  // Read barcode from scanned item.
  String _getBarcode(Map<String, dynamic> item) {
    return (item['serial_number'] ?? item['barcode'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
  }

  // Get battery capacity from model code in barcode.
  String _getCapacityFromBarcode(String barcode) {
    if (!barcode.startsWith('JPL') || barcode.length < 4) {
      return 'Unknown';
    }

    const modelCodes = {
      'C': '150',
      'J': '170',
      'D': '200',
      'E': '230',
      'F': '250',
    };

    return modelCodes[barcode[3]] ?? 'Unknown';
  }

  // Group batteries by Model Name + Capacity.
  Map<String, List<Map<String, dynamic>>> get groupedBatteries {
    final Map<String, List<Map<String, dynamic>>> groups = {};

    for (final item in scannedItems) {
      final barcode = _getBarcode(item);

      final existingModel = (item['model_name'] ?? '')
          .toString()
          .trim();

      final model = existingModel.isNotEmpty
          ? existingModel
          : (barcode.startsWith('JPL') ? 'JUPITOUS' : 'Model Not Available');

      final existingCapacity = (item['capacity_ah'] ?? item['ah'] ?? '')
          .toString()
          .trim();

      final capacity = existingCapacity.isNotEmpty
          ? existingCapacity
          : _getCapacityFromBarcode(barcode);

      final groupKey = '$model|||$capacity';

      groups.putIfAbsent(groupKey, () => []);
      groups[groupKey]!.add(item);
    }

    return groups;
  }

  // Sort groups by model name and then capacity.
  List<String> get sortedGroupKeys {
    final keys = groupedBatteries.keys.toList();

    keys.sort((a, b) {
      final aParts = a.split('|||');
      final bParts = b.split('|||');

      final modelCompare = aParts[0].compareTo(bParts[0]);

      if (modelCompare != 0) {
        return modelCompare;
      }

      final aCapacity = int.tryParse(aParts[1]);
      final bCapacity = int.tryParse(bParts[1]);

      if (aCapacity == null && bCapacity == null) {
        return aParts[1].compareTo(bParts[1]);
      }

      if (aCapacity == null) return 1;
      if (bCapacity == null) return -1;

      return aCapacity.compareTo(bCapacity);
    });

    return keys;
  }

  // Convert serial numbers into compact ranges.
  // Example: ABC0011, ABC0012, ABC0013 -> ABC0011-ABC0013
  List<String> getCompactSerialNumbers(
      List<Map<String, dynamic>> group,
      ) {
    final Map<String, List<int>> serialGroups = {};
    final List<String> otherSerials = [];

    for (final item in group) {
      final serial = (item['serial_number'] ??
          item['barcode'] ??
          'Unknown')
          .toString()
          .trim();

      final match = RegExp(r'^(.*?)(\d+)$').firstMatch(serial);

      if (match == null) {
        otherSerials.add(serial);
        continue;
      }

      final prefix = match.group(1)!;
      final numberText = match.group(2)!;
      final number = int.tryParse(numberText);

      if (number == null) {
        otherSerials.add(serial);
        continue;
      }

      final key = '$prefix|||${numberText.length}';

      serialGroups.putIfAbsent(key, () => []);

      if (!serialGroups[key]!.contains(number)) {
        serialGroups[key]!.add(number);
      }
    }

    final List<String> result = [];

    for (final entry in serialGroups.entries) {
      final parts = entry.key.split('|||');
      final prefix = parts[0];
      final width = int.parse(parts[1]);

      final numbers = entry.value..sort();

      if (numbers.isEmpty) continue;

      int rangeStart = numbers.first;
      int previous = numbers.first;

      for (int i = 1; i <= numbers.length; i++) {
        final bool isLast = i == numbers.length;

        if (!isLast && numbers[i] == previous + 1) {
          previous = numbers[i];
          continue;
        }

        final startText = rangeStart.toString().padLeft(width, '0');
        final endText = previous.toString().padLeft(width, '0');

        if (rangeStart == previous) {
          result.add('$prefix$startText');
        } else {
          result.add('$prefix$startText-$prefix$endText');
        }

        if (!isLast) {
          rangeStart = numbers[i];
          previous = numbers[i];
        }
      }
    }

    result.addAll(otherSerials);
    result.sort();

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final groups = groupedBatteries;
    final groupKeys = sortedGroupKeys;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        title: const Text(
          'INVOICE PRODUCT SUMMARY',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),

      body: scannedItems.isEmpty
          ? const Center(
        child: Text('No batteries scanned yet.'),
      )
          : Column(
        children: [
          const SizedBox(height: 10),

          const Text(
            'Invoice Creation - Step 2 of 6',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 12),

          const LinearProgressIndicator(
            value: 2 / 6,
            color: Color(0xFF16A36A),
          ),

          // Summary header.
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF123B70),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _summaryValue(
                    'TOTAL GROUPS',
                    '${groups.length}',
                  ),
                ),

                Expanded(
                  child: _summaryValue(
                    'TOTAL BATTERIES',
                    '${scannedItems.length}',
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ),

          // Battery groups.
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                16,
              ),
              itemCount: groupKeys.length,
              itemBuilder: (context, index) {
                final groupKey = groupKeys[index];
                final parts = groupKey.split('|||');

                final modelName = parts[0];
                final capacity = parts[1];
                final group = groups[groupKey]!;

                return _buildBatteryGroup(
                  modelName: modelName,
                  capacity: capacity,
                  group: group,
                  groupNumber: index + 1,
                );
              },
            ),
          ),

          // Bottom continue section.
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                12,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Batteries',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        '${scannedItems.length} Units',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B70),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GenerateInvoiceScreen(
                              scannedItems: scannedItems,
                              onContinue: (invoiceSummary) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        CustomerDetailsScreen(
                                          invoiceSummary:
                                          invoiceSummary,
                                          onContinue: (
                                              CustomerDetails customer,
                                              Map<String, dynamic>
                                              invoiceData,
                                              ) {
                                            Navigator.pop(context, {
                                              'customer': customer,
                                              'invoiceSummary':
                                              invoiceData,
                                            });
                                          },
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        const Color(0xFF123B70),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'CONTINUE TO INVOICE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Summary value widget.
  Widget _summaryValue(
      String title,
      String value, {
        bool alignEnd = false,
      }) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // Battery group card.
  Widget _buildBatteryGroup({
    required String modelName,
    required String capacity,
    required List<Map<String, dynamic>> group,
    required int groupNumber,
  }) {
    final compactSerials = getCompactSerialNumbers(group);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Group header.
          Container(
            padding: const EdgeInsets.all(15),
            decoration: const BoxDecoration(
              color: Color(0xFFF0F4F9),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                Container(
                  height: 45,
                  width: 45,
                  decoration: BoxDecoration(
                    color: const Color(0xFF123B70),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.battery_charging_full,
                    color: Colors.white,
                    size: 27,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        modelName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B70),
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        capacity == 'Unknown'
                            ? 'Capacity Unknown'
                            : '$capacity AH',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text('Group $groupNumber'),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1F3E8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${group.length} Units',
                    style: const TextStyle(
                      color: Color(0xFF16733B),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Serial number heading.
          const Padding(
            padding: EdgeInsets.fromLTRB(15, 14, 15, 8),
            child: Text(
              'BATTERY SERIAL NUMBERS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 0.7,
              ),
            ),
          ),

          // Compact serial ranges.
          ...compactSerials.map((serialRange) {
            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Colors.grey.shade200,
                  ),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 18,
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: SelectableText(
                      serialRange,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Group quantity.
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Group Quantity',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                Text(
                  '${group.length} Batteries',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF123B70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
