import 'package:flutter/material.dart';

import '../services/product_price_service.dart';
import 'invoice/customer_details_screen.dart';
import '../../models/customer_details.dart';

class GenerateInvoiceScreen extends StatefulWidget {
  final List<Map<String, dynamic>> scannedItems;
  final ValueChanged<Map<String, dynamic>>? onContinue;

  const GenerateInvoiceScreen({
    super.key,
    required this.scannedItems,
    this.onContinue,
  });

  @override
  State<GenerateInvoiceScreen> createState() =>
      _GenerateInvoiceScreenState();
}

class _GenerateInvoiceScreenState
    extends State<GenerateInvoiceScreen> {
  final ProductPriceService _priceService = ProductPriceService();

  Map<String, double> basePrices = {};

  // Advance amount fetched from Firebase
  double advancePerBattery = 0.0;

  // Advance toggle is OFF by default
  bool isAdvancePaymentEnabled = false;

  bool isLoadingPrices = true;
  bool isContinuing = false;

  String? priceError;

  String selectedState = 'Uttar Pradesh';
  double selectedDiscount = 0.0;

  static const double gstRate = 18.0;

  static const Color primaryColor = Color(0xFF172B4D);
  static const Color backgroundColor = Color(0xFFF5F6FA);

  final List<String> indianStates = [
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chhattisgarh',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'Tripura',
    'Uttar Pradesh',
    'Uttarakhand',
    'West Bengal',
    'Andaman and Nicobar Islands',
    'Chandigarh',
    'Dadra and Nagar Haveli and Daman and Diu',
    'Delhi',
    'Jammu and Kashmir',
    'Ladakh',
    'Lakshadweep',
    'Puducherry',
  ];

  bool get isInterState => selectedState != 'Uttar Pradesh';

  @override
  void initState() {
    super.initState();
    loadPricesFromFirebase();
  }

  // FETCH PRODUCT PRICES AND ADVANCE AMOUNT FROM FIREBASE
  Future<void> loadPricesFromFirebase() async {
    if (mounted) {
      setState(() {
        isLoadingPrices = true;
        priceError = null;
      });
    }

    try {
      final results = await Future.wait<dynamic>([
        _priceService.fetchBasePrices(),
        _priceService.fetchAdvancePerBattery(),
      ]);

      final prices = results[0] as Map<String, double>;
      final advance = results[1] as double;

      if (!mounted) return;

      setState(() {
        basePrices = prices;
        advancePerBattery = advance;
        isLoadingPrices = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        priceError = e.toString();
        isLoadingPrices = false;
      });
    }
  }

  // NORMALIZE BATTERY CAPACITY
  String normalizeCapacity(String capacity) {
    String value = capacity.trim().toUpperCase();

    value = value.replaceAll(RegExp(r'\s+'), ' ');

    if (value == '170R') {
      return '170 AH';
    }

    if (!value.contains('AH')) {
      value = '$value AH';
    }

    return value;
  }

  // GROUP SCANNED BATTERIES BY MODEL + CAPACITY
  Map<String, List<Map<String, dynamic>>> get groupedItems {
    final Map<String, List<Map<String, dynamic>>> groups = {};

    for (final item in widget.scannedItems) {
      final rawCapacity =
      (item['capacity_ah'] ?? item['ah'] ?? '')
          .toString()
          .trim();

      if (rawCapacity.isEmpty) continue;

      final capacity = normalizeCapacity(rawCapacity);

      final modelName =
      (item['model_name'] ?? item['modelName'] ?? '')
          .toString()
          .trim();

      final model = modelName.isEmpty
          ? 'Jupitous Battery'
          : modelName;

      final groupKey = '$model|||$capacity';

      groups.putIfAbsent(groupKey, () => []);
      groups[groupKey]!.add(item);
    }

    return groups;
  }

  String getModelName(String groupKey) {
    return groupKey.split('|||').first;
  }

  String getCapacity(String groupKey) {
    final parts = groupKey.split('|||');

    if (parts.length > 1) {
      return parts[1];
    }

    return '';
  }

  // GET SERIAL NUMBERS
  List<String> getSerialNumbers(
      List<Map<String, dynamic>> items,
      ) {
    return items
        .map((item) =>
        (item['serial_number'] ??
            item['serialNumber'] ??
            item['barcode'] ??
            '')
            .toString()
            .trim())
        .where((serial) => serial.isNotEmpty)
        .toList();
  }

  // COMPRESS CONSECUTIVE SERIAL NUMBERS
  List<String> getCompactSerialNumbers(
      List<Map<String, dynamic>> items,
      ) {
    final serials = getSerialNumbers(items);

    final Map<String, List<int>> serialGroups = {};
    final List<String> otherSerials = [];

    for (final serial in serials) {
      final match = RegExp(r'^(.*?)(\d+)$').firstMatch(serial);

      if (match == null) {
        otherSerials.add(serial);
        continue;
      }

      final prefix = match.group(1)!;
      final numberText = match.group(2)!;
      final number = int.parse(numberText);

      final key = '$prefix|||${numberText.length}';

      serialGroups.putIfAbsent(key, () => []);
      serialGroups[key]!.add(number);
    }

    final List<String> result = [];

    for (final entry in serialGroups.entries) {
      final parts = entry.key.split('|||');
      final prefix = parts[0];
      final padding = int.parse(parts[1]);

      final numbers = entry.value.toSet().toList()..sort();

      if (numbers.isEmpty) continue;

      int start = numbers.first;
      int previous = numbers.first;

      for (int i = 1; i < numbers.length; i++) {
        final current = numbers[i];

        if (current == previous + 1) {
          previous = current;
          continue;
        }

        if (start == previous) {
          result.add(
            '$prefix${start.toString().padLeft(padding, '0')}',
          );
        } else {
          result.add(
            '$prefix${start.toString().padLeft(padding, '0')}-'
                '$prefix${previous.toString().padLeft(padding, '0')}',
          );
        }

        start = current;
        previous = current;
      }

      if (start == previous) {
        result.add(
          '$prefix${start.toString().padLeft(padding, '0')}',
        );
      } else {
        result.add(
          '$prefix${start.toString().padLeft(padding, '0')}-'
              '$prefix${previous.toString().padLeft(padding, '0')}',
        );
      }
    }

    result.addAll(otherSerials);

    return result;
  }

  // GET BASE PRICE
  double getBasePrice(String groupKey) {
    final capacity = getCapacity(groupKey);

    return basePrices[normalizeCapacity(capacity)] ?? 0.0;
  }

  int getQuantity(String groupKey) {
    return groupedItems[groupKey]?.length ?? 0;
  }

  // TOTAL BATTERY QUANTITY
  int get totalBatteryQuantity {
    return groupedItems.values.fold(
      0,
          (sum, items) => sum + items.length,
    );
  }

  // TOTAL ADVANCE PAYMENT
  // Advance is calculated only when toggle is ON.
  double get totalAdvancePayment {
    if (!isAdvancePaymentEnabled) {
      return 0.0;
    }

    return totalBatteryQuantity * advancePerBattery;
  }

  // BALANCE PAYABLE
  double get balancePayable {
    return finalAmount - totalAdvancePayment;
  }

  double getProductTotal(String groupKey) {
    return getBasePrice(groupKey) * getQuantity(groupKey);
  }

  double get totalBasePrice {
    return groupedItems.keys.fold(
      0.0,
          (sum, groupKey) => sum + getProductTotal(groupKey),
    );
  }

  bool get hasMissingPrices {
    if (groupedItems.isEmpty) return true;

    return groupedItems.keys.any(
          (groupKey) => getBasePrice(groupKey) <= 0,
    );
  }

  // DISCOUNT CALCULATION
  double get discountAmount =>
      totalBasePrice * selectedDiscount / 100;

  double get taxableAmount =>
      totalBasePrice - discountAmount;

  // GST CALCULATION
  double get gstAmount =>
      taxableAmount * gstRate / 100;

  double get cgstAmount => gstAmount / 2;

  double get sgstAmount => gstAmount / 2;

  // FINAL INVOICE AMOUNT
  double get finalAmount =>
      taxableAmount + gstAmount;

  String money(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  // INVOICE SUMMARY FOR NEXT SCREEN
  Map<String, dynamic> get invoiceSummary {
    return {
      'customerState': selectedState,
      'isInterState': isInterState,
      'gstRate': gstRate,
      'discountPercentage': selectedDiscount,

      'totalBasePrice': totalBasePrice,
      'discountAmount': discountAmount,
      'taxableAmount': taxableAmount,

      'gstAmount': gstAmount,
      'cgstAmount': isInterState ? 0.0 : cgstAmount,
      'sgstAmount': isInterState ? 0.0 : sgstAmount,
      'igstAmount': isInterState ? gstAmount : 0.0,

      'finalAmount': finalAmount,

      // ADVANCE PAYMENT DETAILS
      'isAdvancePaymentEnabled': isAdvancePaymentEnabled,
      'advancePerBattery': advancePerBattery,
      'totalBatteryQuantity': totalBatteryQuantity,
      'totalAdvancePayment': totalAdvancePayment,
      'balancePayable': balancePayable,

      // PRODUCT DETAILS
      'products': groupedItems.entries.map((entry) {
        final groupKey = entry.key;
        final items = entry.value;

        final serialNumbers = getSerialNumbers(items);
        final serialRanges = getCompactSerialNumbers(items);

        return {
          'modelName': getModelName(groupKey),
          'model_name': getModelName(groupKey),
          'capacity': getCapacity(groupKey),
          'quantity': items.length,
          'basePrice': getBasePrice(groupKey),
          'total': getProductTotal(groupKey),
          'serialNumbers': serialNumbers,
          'serialRanges': serialRanges,
          'serialRange': serialRanges.join(', '),
        };
      }).toList(),

      'scannedItems': widget.scannedItems,
    };
  }

  // CONTINUE TO CUSTOMER DETAILS
  Future<void> continueToInvoice() async {
    if (hasMissingPrices) {
      showMessage(
        'Please check product prices before continuing.',
        isError: true,
      );
      return;
    }

    if (totalAdvancePayment > finalAmount) {
      showMessage(
        'Advance payment cannot exceed invoice amount.',
        isError: true,
      );
      return;
    }

    if (isContinuing) return;

    setState(() {
      isContinuing = true;
    });

    try {
      final summary = invoiceSummary;

      if (widget.onContinue != null) {
        widget.onContinue!(summary);
        return;
      }

      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CustomerDetailsScreen(
            invoiceSummary: summary,
            onContinue: (
                CustomerDetails customer,
                Map<String, dynamic> invoiceData,
                ) {
              Navigator.pop(context, {
                'customer': customer,
                'invoiceSummary': invoiceData,
              });
            },
          ),
        ),
      );

      if (!mounted) return;

      if (result != null) {
        showMessage('Customer details saved successfully.');
      }
    } catch (e) {
      if (!mounted) return;

      showMessage(
        'Unable to open Customer Details: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isContinuing = false;
        });
      }
    }
  }

  void showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final capacities = groupedItems.keys.toList()
      ..sort((a, b) {
        final modelCompare =
        getModelName(a).compareTo(getModelName(b));

        if (modelCompare != 0) return modelCompare;

        return getCapacity(a).compareTo(getCapacity(b));
      });

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'GENERATE INVOICE',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      body: _buildBody(capacities),
    );
  }

  Widget _buildBody(List<String> capacities) {
    if (isLoadingPrices) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Fetching prices...'),
          ],
        ),
      );
    }

    if (priceError != null) {
      return _buildErrorView();
    }

    if (capacities.isEmpty) {
      return const Center(
        child: Text('No scanned products found.'),
      );
    }

    return SafeArea(
      top: false,
      bottom: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),

            const Center(
              child: Text(
                'Invoice Creation - Step 3 of 6',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),

            const SizedBox(height: 12),

            const LinearProgressIndicator(
              value: 3 / 6,
              color: Color(0xFF16A36A),
            ),

            const SizedBox(height: 10),

            sectionTitle('Customer Details'),

            const SizedBox(height: 12),

            customerStateCard(),

            const SizedBox(height: 24),

            sectionTitle('Product Summary'),

            const SizedBox(height: 12),

            ...capacities.map(productCard),

            const SizedBox(height: 12),

            sectionTitle('Invoice Discount'),

            const SizedBox(height: 12),

            discountCard(),

            const SizedBox(height: 24),

            sectionTitle('Invoice Calculation'),

            const SizedBox(height: 12),

            calculationCard(),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: hasMissingPrices || isContinuing
                    ? null
                    : continueToInvoice,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade400,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isContinuing
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text(
                  'CONTINUE TO CUSTOMER DETAILS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            if (hasMissingPrices) ...[
              const SizedBox(height: 10),
              const Text(
                'Base Price is missing for one or more products. '
                    'Check Firebase document IDs and basePrice fields.',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 45,
            ),

            const SizedBox(height: 12),

            const Text(
              'Unable to fetch Firebase prices.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              priceError ?? '',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: loadPricesFromFirebase,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: primaryColor,
      ),
    );
  }

  Widget customerStateCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customer State',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<String>(
            value: selectedState,
            isExpanded: true,
            decoration: inputDecoration(),
            items: indianStates.map((state) {
              return DropdownMenuItem<String>(
                value: state,
                child: Text(state),
              );
            }).toList(),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                selectedState = value;
              });
            },
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.receipt_long,
                size: 18,
                color: Colors.blueGrey,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  isInterState
                      ? 'GST Type: IGST'
                      : 'GST Type: CGST + SGST',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget productCard(String groupKey) {
    final modelName = getModelName(groupKey);
    final capacity = getCapacity(groupKey);

    final items = groupedItems[groupKey] ?? [];

    final quantity = getQuantity(groupKey);
    final basePrice = getBasePrice(groupKey);
    final productTotal = getProductTotal(groupKey);

    final serialRanges = getCompactSerialNumbers(items);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modelName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Capacity: $capacity',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Qty: $quantity',
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          detailRow('Base Price / Battery', money(basePrice)),

          detailRow('Quantity', quantity.toString()),

          const SizedBox(height: 8),

          const Text(
            'Serial Number Range',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          ...serialRanges.map(
                (serial) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                serial,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.blueGrey,
                ),
              ),
            ),
          ),

          const Divider(height: 16),

          detailRow(
            'Total Base Price',
            money(productTotal),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget discountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Discount',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          DropdownButtonFormField<double>(
            value: selectedDiscount,
            isExpanded: true,
            decoration: inputDecoration(),
            items: List.generate(12, (index) {
              return DropdownMenuItem<double>(
                value: index.toDouble(),
                child: Text('$index%'),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedDiscount = value ?? 0.0;
              });
            },
          ),

          const SizedBox(height: 16),

          detailRow('Total Base Price', money(totalBasePrice)),

          detailRow(
            'Discount ($selectedDiscount%)',
            '- ${money(discountAmount)}',
            valueColor: Colors.red,
          ),

          const Divider(height: 20),

          detailRow(
            'Amount After Discount',
            money(taxableAmount),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget calculationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        children: [
          detailRow('Total Base Price', money(totalBasePrice)),

          detailRow(
            'Total Discount',
            '- ${money(discountAmount)}',
            valueColor: Colors.red,
          ),

          detailRow('Taxable Amount', money(taxableAmount)),

          detailRow(
            'GST Rate',
            '${gstRate.toStringAsFixed(0)}%',
          ),

          if (isInterState) ...[
            detailRow('IGST Amount', money(gstAmount)),
          ] else ...[
            detailRow('CGST (9%)', money(cgstAmount)),
            detailRow('SGST (9%)', money(sgstAmount)),
          ],

          const Divider(height: 24),

          detailRow(
            'Final Invoice Amount',
            money(finalAmount),
            isBold: true,
            valueColor: Colors.green.shade700,
          ),

          const Divider(height: 24),

          // ADVANCE PAYMENT SWITCH
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.grey.shade300,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Advance Payment',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        isAdvancePaymentEnabled
                            ? 'Customer is paying advance'
                            : 'No advance payment',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                ),

                Switch(
                  value: isAdvancePaymentEnabled,
                  activeColor: Colors.green,
                  onChanged: (value) {
                    setState(() {
                      isAdvancePaymentEnabled = value;
                    });
                  },
                ),
              ],
            ),
          ),

          if (isAdvancePaymentEnabled) ...[
            detailRow(
              'Total Batteries',
              totalBatteryQuantity.toString(),
            ),

            detailRow(
              'Advance Per Battery',
              money(advancePerBattery),
            ),

            detailRow(
              'Less: Advance Payment',
              '- ${money(totalAdvancePayment)}',
              isBold: true,
              valueColor: Colors.red,
            ),
          ] else ...[
            detailRow(
              'Advance Payment',
              money(0),
            ),
          ],

          const Divider(height: 24),

          detailRow(
            'Balance Payable',
            money(balancePayable),
            isBold: true,
            valueColor: Colors.green.shade700,
          ),
        ],
      ),
    );
  }

  Widget detailRow(
      String label,
      String value, {
        bool isBold = false,
        Color? valueColor,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBold
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold
                  ? FontWeight.bold
                  : FontWeight.w500,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration inputDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: Colors.grey.shade300,
        ),
      ),
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}