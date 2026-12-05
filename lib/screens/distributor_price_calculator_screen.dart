
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jupitous_erp/services/product_price_service.dart';

class DistributorPriceCalculatorScreen extends StatefulWidget {
  const DistributorPriceCalculatorScreen({super.key});

  @override
  State<DistributorPriceCalculatorScreen> createState() =>
      _DistributorPriceCalculatorScreenState();
}

class _DistributorPriceCalculatorScreenState
    extends State<DistributorPriceCalculatorScreen> {
  static const Color navy = Color(0xFF142D4E);
  static const Color green = Color(0xFF128C7E);
  static const String companyState = 'Uttar Pradesh';

  final ProductPriceService _priceService = ProductPriceService();
  Map<String, double> basePrices = {};
  bool isLoading = true;
  String? loadError;

  final List<int> capacities = [150, 170, 200, 230, 250];

  final Map<int, TextEditingController> quantityControllers = {};
  final TextEditingController discountController =
  TextEditingController(text: '0');

  String selectedState = companyState;

  final List<String> states = [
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
    'Delhi',
    'Jammu and Kashmir',
    'Ladakh',
    'Puducherry',
  ];

  @override
  void initState() {
    super.initState();

    for (final capacity in capacities) {
      quantityControllers[capacity] =
          TextEditingController(text: '0');
    }

    _loadBasePrices();
  }

  Future<void> _loadBasePrices() async {
    try {
      final prices = await _priceService.fetchBasePrices();

      if (!mounted) return;
      setState(() {
        basePrices = prices;
        isLoading = false;
        loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        loadError = e.toString();
      });
    }
  }

  @override
  void dispose() {
    for (final controller in quantityControllers.values) {
      controller.dispose();
    }
    discountController.dispose();
    super.dispose();
  }

  double get discountPercentage {
    final value =
        double.tryParse(discountController.text.trim()) ?? 0;
    return value.clamp(0, 100).toDouble();
  }

  bool get isInterState => selectedState != companyState;

  double get totalBaseAmount {
    double total = 0;

    for (final capacity in capacities) {
      final quantity =
          int.tryParse(quantityControllers[capacity]!.text) ?? 0;

      final price = getBasePrice(capacity);
      total += price * quantity;
    }

    return total;
  }

  double get discountAmount =>
      totalBaseAmount * discountPercentage / 100;

  double get taxableAmount => totalBaseAmount - discountAmount;

  double get gstAmount => taxableAmount * 18 / 100;

  double get cgstAmount => isInterState ? 0 : gstAmount / 2;

  double get sgstAmount => isInterState ? 0 : gstAmount / 2;

  double get igstAmount => isInterState ? gstAmount : 0;

  double get grandTotal => taxableAmount + gstAmount;

  double getBasePrice(int capacity) {
    final key = '$capacity AH';
    return basePrices[key] ??
        basePrices['${capacity}AH'] ??
        0.0;
  }

  int getQuantity(int capacity) {
    return int.tryParse(
      quantityControllers[capacity]!.text.trim(),
    ) ??
        0;
  }

  String money(double value) {
    return '₹ ${value.toStringAsFixed(2)}';
  }

  Widget amountRow(
      String title,
      double amount, {
        bool bold = false,
        Color? color,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                bold ? FontWeight.bold : FontWeight.w500,
                color: color ?? const Color(0xFF343A40),
              ),
            ),
          ),
          Text(
            money(amount),
            style: TextStyle(
              fontSize: 14,
              fontWeight:
              bold ? FontWeight.bold : FontWeight.w600,
              color: color ?? navy,
            ),
          ),
        ],
      ),
    );
  }


  Widget buildBatteryRow(int capacity) {
    final price = getBasePrice(capacity);
    final quantity = getQuantity(capacity);
    final total = price * quantity;

    final priceMissing =
        !basePrices.containsKey('$capacity AH') &&
            !basePrices.containsKey('${capacity}AH');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E5EB)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$capacity AH Battery',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              SizedBox(
                width: 85,
                child: TextField(
                  controller: quantityControllers[capacity],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Qty',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (value) {
                    final cleaned = value.replaceFirst(
                      RegExp(r'^0+(?=\d)'),
                      '',
                    );

                    if (cleaned != value) {
                      final controller =
                      quantityControllers[capacity]!;

                      controller.value = TextEditingValue(
                        text: cleaned,
                        selection: TextSelection.collapsed(
                          offset: cleaned.length,
                        ),
                      );
                    }

                    setState(() {});
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                priceMissing
                    ? 'Base Price: Not configured'
                    : 'Base Price: ${money(price)}',
                style: TextStyle(
                  fontSize: 12,
                  color: priceMissing ? Colors.red : Colors.grey[700],
                ),
              ),
              Text(
                'Total: ${money(total)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final hasMissingPrice = capacities.any((capacity) {
      final key = '$capacity AH';
      final alternateKey = '${capacity}AH';
      return !basePrices.containsKey(key) &&
          !basePrices.containsKey(alternateKey);
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text(
          'PRICE CALCULATOR',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('Loading battery prices...'),
                ],
              ),
            )
          : loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Battery prices could not be loaded.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          loadError!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              isLoading = true;
                              loadError = null;
                            });
                            _loadBasePrices();
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('RETRY'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
        // Extra bottom space keeps the RESET button clear of Android navigation.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'SELECT BATTERY QUANTITY',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: navy,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 10),

            ...capacities.map(buildBatteryRow),

            const SizedBox(height: 12),

            // Distributor state selection
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE0E5EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DISTRIBUTOR STATE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedState,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: states.map((state) {
                      return DropdownMenuItem(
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
                  const SizedBox(height: 10),
                  Text(
                    isInterState
                        ? 'GST Type: IGST @ 18%'
                        : 'GST Type: CGST @ 9% + SGST @ 9%',
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Discount input
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE0E5EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DISCOUNT',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: discountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Enter discount percentage',
                      suffixText: '%',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Price summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE0E5EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'PRICE SUMMARY',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const Divider(height: 22),

                  amountRow('Total Base Price', totalBaseAmount),
                  amountRow(
                    'Discount (${discountPercentage.toStringAsFixed(2)}%)',
                    discountAmount,
                    color: Colors.red,
                  ),
                  amountRow('Taxable Amount', taxableAmount),

                  const Divider(height: 18),

                  if (isInterState) ...[
                    amountRow('IGST @ 18%', igstAmount),
                  ] else ...[
                    amountRow('CGST @ 9%', cgstAmount),
                    amountRow('SGST @ 9%', sgstAmount),
                  ],

                  const Divider(height: 18),

                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'FINAL AMOUNT',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Text(
                          money(grandTotal),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (hasMissingPrice) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Some battery base prices are not available. '
                          'Please check the product prices in Firebase.',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  for (final controller
                  in quantityControllers.values) {
                    controller.text = '0';
                  }
                  discountController.text = '0';
                  selectedState = companyState;
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('RESET CALCULATOR'),
            ),
          ],
        ),
      ),
    );
  }
}
