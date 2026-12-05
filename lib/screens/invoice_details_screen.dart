
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InvoiceProductSummary {
  final int productId;
  final String model;
  final int quantity;
  final List<String> serialNumbers;
  final double basePrice;
  final double gstRate;

  const InvoiceProductSummary({
    required this.productId,
    required this.model,
    required this.quantity,
    required this.serialNumbers,
    required this.basePrice,
    required this.gstRate,
  });
}

class InvoiceDetailsScreen extends StatefulWidget {
  final List<InvoiceProductSummary> scannedProducts;
  final bool isInterState;
  final ValueChanged<Map<String, dynamic>> onGenerateInvoice;

  const InvoiceDetailsScreen({
    super.key,
    required this.scannedProducts,
    required this.onGenerateInvoice,
    this.isInterState = false,
  });

  @override
  State<InvoiceDetailsScreen> createState() =>
      _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  final customerNameController = TextEditingController();
  final mobileController = TextEditingController();
  final addressController = TextEditingController();
  final cityController = TextEditingController();
  final districtController = TextEditingController();
  final stateController = TextEditingController();
  final pinCodeController = TextEditingController();
  final gstinController = TextEditingController();
  final ewayBillController = TextEditingController();

  DateTime invoiceDate = DateTime.now();

  String transportMode = 'Road';

  bool isEwayBillApplicable = false;
  bool isLoadingInvoiceNumber = true;
  bool isGeneratingInvoice = false;

  String? invoiceNumber;
  String? invoiceNumberError;

  final Map<int, double> discounts = {};

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  String get financialYear {
    final now = invoiceDate;
    final startYear = now.month >= 4 ? now.year : now.year - 1;
    final endYear = startYear + 1;

    return '${startYear.toString().substring(2)}-'
        '${endYear.toString().substring(2)}';
  }

  @override
  void initState() {
    super.initState();

    for (int i = 0; i < widget.scannedProducts.length; i++) {
      discounts[i] = 0;
    }

    fetchInvoiceNumber();
  }

  @override
  void dispose() {
    customerNameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    cityController.dispose();
    districtController.dispose();
    stateController.dispose();
    pinCodeController.dispose();
    gstinController.dispose();
    ewayBillController.dispose();

    super.dispose();
  }

  // FETCH NEXT INVOICE NUMBER WITHOUT INCREMENTING
  Future<void> fetchInvoiceNumber() async {
    if (!mounted) return;

    setState(() {
      isLoadingInvoiceNumber = true;
      invoiceNumberError = null;
      invoiceNumber = null;
    });

    try {
      final counterRef =
      firestore.collection('invoice_counters').doc(financialYear);

      final snapshot = await counterRef.get();

      if (!snapshot.exists) {
        throw Exception(
          'Invoice counter document not found: $financialYear',
        );
      }

      final data = snapshot.data() ?? {};

      final lastNumber =
          (data['lastNumber'] as num?)?.toInt() ?? 1000;

      final prefix =
      (data['prefix'] ?? 'JP/$financialYear/IN/').toString();

      if (!mounted) return;

      setState(() {
        invoiceNumber = '$prefix${lastNumber + 1}';
        isLoadingInvoiceNumber = false;
        invoiceNumberError = null;
      });
    } catch (e) {
      debugPrint('Invoice Number Fetch Error: $e');

      if (!mounted) return;

      setState(() {
        invoiceNumberError = e.toString();
        isLoadingInvoiceNumber = false;
      });
    }
  }

  // RESERVE INVOICE NUMBER USING FIREBASE TRANSACTION
  Future<String> generateInvoiceNumber() async {
    final counterRef =
    firestore.collection('invoice_counters').doc(financialYear);

    return firestore.runTransaction<String>((transaction) async {
      final snapshot = await transaction.get(counterRef);

      if (!snapshot.exists) {
        throw Exception('Invoice counter document not found');
      }

      final data = snapshot.data() ?? {};

      final lastNumber =
          (data['lastNumber'] as num?)?.toInt() ?? 1000;

      final prefix =
      (data['prefix'] ?? 'JP/$financialYear/IN/').toString();

      final nextNumber = lastNumber + 1;
      final generatedNumber = '$prefix$nextNumber';

      transaction.update(counterRef, {
        'lastNumber': nextNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return generatedNumber;
    });
  }

  // SUBTOTAL
  double get subtotal {
    double total = 0;

    for (final product in widget.scannedProducts) {
      total += product.quantity * product.basePrice;
    }

    return total;
  }

  // TOTAL DISCOUNT
  double get discountTotal {
    double total = 0;

    for (int i = 0; i < widget.scannedProducts.length; i++) {
      final product = widget.scannedProducts[i];
      final discount = discounts[i] ?? 0;

      total += product.quantity *
          product.basePrice *
          discount /
          100;
    }

    return total;
  }

  double get taxableTotal => subtotal - discountTotal;

  // GST CALCULATION
  double get totalGst {
    double total = 0;

    for (int i = 0; i < widget.scannedProducts.length; i++) {
      final product = widget.scannedProducts[i];
      final discount = discounts[i] ?? 0;

      final lineAmount = product.quantity * product.basePrice;

      final taxable =
          lineAmount - (lineAmount * discount / 100);

      total += taxable * product.gstRate / 100;
    }

    return total;
  }

  double get grandTotal => taxableTotal + totalGst;

  int get totalQuantity {
    return widget.scannedProducts.fold(
      0,
          (sum, product) => sum + product.quantity,
    );
  }

  // SELECT INVOICE DATE
  Future<void> selectInvoiceDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: invoiceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selectedDate != null && mounted) {
      setState(() {
        invoiceDate = selectedDate;
      });

      await fetchInvoiceNumber();
    }
  }

  // GENERATE FINAL INVOICE
  Future<void> generateInvoice() async {
    if (isGeneratingInvoice) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (isLoadingInvoiceNumber || invoiceNumber == null) {
      return;
    }

    setState(() {
      isGeneratingInvoice = true;
    });

    try {
      // RESERVE ACTUAL INVOICE NUMBER
      final currentInvoiceNumber = await generateInvoiceNumber();

      if (!mounted) return;

      setState(() {
        invoiceNumber = currentInvoiceNumber;
      });

      // INVOICE DETAILS
      final invoiceDetails = {
        'invoiceNumber': currentInvoiceNumber,
        'invoiceDate': invoiceDate,
        'transportMode': transportMode,
        'eWayBillNo': isEwayBillApplicable
            ? ewayBillController.text.trim()
            : 'Not Applicable',
        'reverseCharge': 'No',
        'paymentTerms': 'Immediate',
      };

      // CUSTOMER DETAILS
      final customer = {
        'name': customerNameController.text.trim(),
        'mobile': mobileController.text.trim(),
        'address': addressController.text.trim(),
        'city': cityController.text.trim(),
        'district': districtController.text.trim(),
        'state': stateController.text.trim(),
        'pincode': pinCodeController.text.trim(),
        'gstin': gstinController.text.trim().isEmpty
            ? 'URP'
            : gstinController.text.trim().toUpperCase(),
      };

      // PRODUCT DETAILS
      final invoiceItems =
      widget.scannedProducts.asMap().entries.map((entry) {
        final index = entry.key;
        final product = entry.value;

        final discount = discounts[index] ?? 0.0;

        final netRate =
            product.basePrice * (1 - discount / 100);

        return {
          'description': product.model,
          'model': product.model,
          'serialNo': product.serialNumbers.join(', '),
          'hsnCode': '85072000',
          'quantity': product.quantity,
          'rate': product.basePrice,
          'discountPercent': discount,
          'afterDiscountPrice': netRate,
          'totalAmountWithoutGst': netRate * product.quantity,
          'gstRate': product.gstRate,
        };
      }).toList();

      final invoiceData = {
        'invoiceDetails': invoiceDetails,
        'customer': customer,
        'placeOfSupply': stateController.text.trim(),

        'invoiceSummary': {
          'items': invoiceItems,
          'subtotal': subtotal,
          'discountTotal': discountTotal,
          'taxableAmount': taxableTotal,
          'gstAmount': totalGst,
          'grandTotal': grandTotal,
        },

        // FLAT DATA FOR COMPATIBILITY
        'invoice_number': currentInvoiceNumber,
        'invoice_date': invoiceDate,
        'transport_mode': transportMode,
        'e_way_bill_no': isEwayBillApplicable
            ? ewayBillController.text.trim()
            : 'Not Applicable',

        'customer_name': customerNameController.text.trim(),
        'mobile': mobileController.text.trim(),
        'address': addressController.text.trim(),
        'city': cityController.text.trim(),
        'district': districtController.text.trim(),
        'state': stateController.text.trim(),
        'pincode': pinCodeController.text.trim(),
        'gstin': gstinController.text.trim(),

        'subtotal': subtotal,
        'discount_total': discountTotal,
        'taxable_total': taxableTotal,
        'gst_total': totalGst,
        'grand_total': grandTotal,

        'products': widget.scannedProducts,
        'discounts': Map<int, double>.from(discounts),
      };

      // SEND DATA TO PARENT SCREEN / PDF PREVIEW CALLBACK
      widget.onGenerateInvoice(invoiceData);
    } catch (e) {
      debugPrint('Invoice Generation Error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invoice generation failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isGeneratingInvoice = false;
        });
      }
    }
  }

  // COMMON TEXT FIELD
  Widget buildField(
      String label,
      TextEditingController controller, {
        TextInputType keyboardType = TextInputType.text,
        bool required = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
        ),
        validator: required
            ? (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label भरना जरूरी है';
          }
          return null;
        }
            : null,
      ),
    );
  }

  // SECTION TITLE
  Widget sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 8),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF0B2C5D)),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // AMOUNT ROW
  Widget amountRow(
      String title,
      double amount, {
        bool bold = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight:
              bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight:
              bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // FULL SCREEN JUPITOUS LOADER
  Widget buildFullScreenLoader() {
    return Container(
      color: Colors.white.withOpacity(0.96),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 30,
            vertical: 35,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 75,
                width: 75,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B2C5D),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.battery_charging_full,
                  color: Colors.white,
                  size: 45,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'JUPITOUS',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: Color(0xFF0B2C5D),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Har Ghar Ki Smart Energy',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 30),
              const SizedBox(
                height: 42,
                width: 42,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Color(0xFF0B2C5D),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isGeneratingInvoice
                    ? 'Generating Your Invoice...'
                    : 'Fetching Invoice Number...',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0B2C5D),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isGeneratingInvoice
                    ? 'Please wait while your invoice is being prepared'
                    : 'Please wait while we connect to Firebase',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.blueGrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // INVOICE NUMBER DISPLAY
  Widget invoiceNumberWidget() {
    if (isLoadingInvoiceNumber) {
      return const Row(
        children: [
          SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Fetching invoice number from Firebase...',
            ),
          ),
        ],
      );
    }

    if (invoiceNumberError != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Unable to fetch invoice number.',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              invoiceNumberError!,
              style: const TextStyle(fontSize: 11),
            ),
            TextButton.icon(
              onPressed: isLoadingInvoiceNumber
                  ? null
                  : fetchInvoiceNumber,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              invoiceNumber ?? '',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF0B2C5D),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice Details'),
        backgroundColor: const Color(0xFF0B2C5D),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // INVOICE INFORMATION
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sectionTitle(
                          'Invoice Information',
                          Icons.receipt_long,
                        ),
                        const Text(
                          'Invoice Number',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        invoiceNumberWidget(),
                        const SizedBox(height: 16),

                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Invoice Date: '
                                    '${invoiceDate.day.toString().padLeft(2, '0')}/'
                                    '${invoiceDate.month.toString().padLeft(2, '0')}/'
                                    '${invoiceDate.year}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: selectInvoiceDate,
                              icon: const Icon(Icons.calendar_month),
                              label: const Text('Change'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        DropdownButtonFormField<String>(
                          value: transportMode,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Transport Mode',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Road',
                              child: Text('Road'),
                            ),
                            DropdownMenuItem(
                              value: 'Rail',
                              child: Text('Rail'),
                            ),
                            DropdownMenuItem(
                              value: 'Air',
                              child: Text('Air'),
                            ),
                            DropdownMenuItem(
                              value: 'Ship',
                              child: Text('Ship'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                transportMode = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'E-Way Bill Applicable',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Switch(
                                value: isEwayBillApplicable,
                                onChanged: (value) {
                                  setState(() {
                                    isEwayBillApplicable = value;

                                    if (!value) {
                                      ewayBillController.clear();
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                        ),

                        if (isEwayBillApplicable)
                          buildField(
                            'E-Way Bill Number *',
                            ewayBillController,
                            required: true,
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // CUSTOMER DETAILS
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sectionTitle('Customer Details', Icons.person),
                        buildField(
                          'Customer Name *',
                          customerNameController,
                          required: true,
                        ),
                        buildField(
                          'Mobile Number *',
                          mobileController,
                          keyboardType: TextInputType.phone,
                          required: true,
                        ),
                        buildField(
                          'Billing Address *',
                          addressController,
                          required: true,
                        ),
                        buildField('City', cityController),
                        buildField('District', districtController),
                        buildField('State', stateController),
                        buildField(
                          'PIN Code',
                          pinCodeController,
                          keyboardType: TextInputType.number,
                        ),
                        buildField('GSTIN (Optional)', gstinController),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // SCANNED PRODUCTS
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sectionTitle(
                          'Scanned Products',
                          Icons.battery_charging_full,
                        ),
                        Text(
                          'Total Scanned Units: $totalQuantity',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 12),

                        ...List.generate(
                          widget.scannedProducts.length,
                              (index) {
                            final product =
                            widget.scannedProducts[index];

                            return Card(
                              color: Colors.grey.shade100,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.model,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text('Quantity: ${product.quantity}'),
                                    Text(
                                      'Base Price: ₹${product.basePrice.toStringAsFixed(2)}',
                                    ),
                                    Text('GST Rate: ${product.gstRate}%'),
                                    const SizedBox(height: 10),

                                    const Text(
                                      'Discount',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),

                                    DropdownButtonFormField<double>(
                                      value: discounts[index] ?? 0,
                                      decoration: const InputDecoration(
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                      items: List.generate(
                                        12,
                                            (i) => DropdownMenuItem(
                                          value: i.toDouble(),
                                          child: Text('$i%'),
                                        ),
                                      ),
                                      onChanged: (value) {
                                        setState(() {
                                          discounts[index] = value ?? 0;
                                        });
                                      },
                                    ),

                                    const SizedBox(height: 10),

                                    ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      title: Text(
                                        'View Serial Numbers '
                                            '(${product.serialNumbers.length})',
                                      ),
                                      children: product.serialNumbers
                                          .map(
                                            (serial) => Padding(
                                          padding:
                                          const EdgeInsets.symmetric(
                                            vertical: 6,
                                            horizontal: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.qr_code,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(serial),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                          .toList(),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // CALCULATION SUMMARY
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sectionTitle(
                          'Invoice Calculation',
                          Icons.calculate,
                        ),
                        amountRow('Subtotal', subtotal),
                        amountRow('Discount', discountTotal),
                        const Divider(),
                        amountRow('Taxable Amount', taxableTotal),
                        amountRow(
                          widget.isInterState ? 'IGST' : 'CGST + SGST',
                          totalGst,
                        ),
                        const Divider(),
                        amountRow(
                          'Grand Total',
                          grandTotal,
                          bold: true,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Final tax breakup और round-off '
                              'Invoice जारी करते समय निर्धारित होंगे।',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // GENERATE BUTTON
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed:
                    isLoadingInvoiceNumber ||
                        invoiceNumber == null ||
                        invoiceNumberError != null ||
                        isGeneratingInvoice
                        ? null
                        : generateInvoice,
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(
                      isGeneratingInvoice
                          ? 'Generating Invoice...'
                          : 'NEXT - Generate Invoice',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B2C5D),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade400,
                    ),
                  ),
                ),

                const SizedBox(height: 25),
              ],
            ),
          ),

          // FULL SCREEN LOADER
          if (isLoadingInvoiceNumber || isGeneratingInvoice)
            Positioned.fill(
              child: buildFullScreenLoader(),
            ),
        ],
      ),
    );
  }
}
