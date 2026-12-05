
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/invoice_number_service.dart';
import 'invoice_pdf_preview_screen.dart';

class InvoiceDetailsScreen extends StatefulWidget {
  final dynamic customer;
  final Map<String, dynamic> invoiceSummary;

  const InvoiceDetailsScreen({
    super.key,
    required this.customer,
    required this.invoiceSummary,
  });

  @override
  State<InvoiceDetailsScreen> createState() =>
      _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState
    extends State<InvoiceDetailsScreen> {

  final _formKey = GlobalKey<FormState>();

  final InvoiceNumberService _invoiceNumberService =
  InvoiceNumberService();

  final TextEditingController invoiceNumberController =
  TextEditingController();

  final TextEditingController placeOfSupplyController =
  TextEditingController();

  final TextEditingController ewayBillController =
  TextEditingController();

  final TextEditingController transporterNameController =
  TextEditingController();

  final TextEditingController transporterIdController =
  TextEditingController();

  final TextEditingController vehicleNumberController =
  TextEditingController();

  final TextEditingController distanceController =
  TextEditingController();

  final TextEditingController poNumberController =
  TextEditingController();

  final TextEditingController dispatchNotesController =
  TextEditingController();

  DateTime invoiceDate = DateTime.now();
  DateTime? ewayBillDate;

  String transportMode = 'Road';
  String invoicePrefix = 'Loading...';
  int lastInvoiceNumber = 0;

  bool isEwayBillApplicable = false;
  bool isGenerating = false;

  bool isLoadingInvoiceData = true;
  String? invoicePrefixError;

  static const Color primaryColor = Color(0xFF172B4D);
  static const Color backgroundColor = Color(0xFFF5F6FA);

  @override
  void initState() {
    super.initState();

    placeOfSupplyController.text =
    (widget.customer.placeOfSupply?.toString().trim().isNotEmpty == true)
        ? widget.customer.placeOfSupply.toString().trim()
        : widget.customer.shippingState.toString().trim();

    loadInvoicePrefix();
  }

  // Fetch invoice prefix from Firestore.

  Future<void> loadInvoicePrefix() async {
    if (!mounted) return;

    setState(() {
      isLoadingInvoiceData = true;
      invoicePrefixError = null;
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('invoice_counters')
          .doc('26-27')
          .get();

      if (!snapshot.exists) {
        throw Exception('Invoice counter document not found');
      }

      final data = snapshot.data();

      final prefix = data?['prefix']?.toString().trim();
      final lastNumber = (data?['lastNumber'] as num?)?.toInt();

      if (prefix == null || prefix.isEmpty) {
        throw Exception('Invoice prefix is empty in Firebase');
      }

      if (lastNumber == null) {
        throw Exception('Last invoice number not found in Firebase');
      }

      if (!mounted) return;

      setState(() {
        invoicePrefix = prefix;
        lastInvoiceNumber = lastNumber;
        invoicePrefixError = null;
      });

    } catch (e) {
      debugPrint('Invoice prefix fetch failed: $e');

      if (!mounted) return;

      setState(() {
        invoicePrefixError = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          isLoadingInvoiceData = false;
        });
      }
    }
  }


  @override
  void dispose() {
    invoiceNumberController.dispose();
    placeOfSupplyController.dispose();
    ewayBillController.dispose();
    transporterNameController.dispose();
    transporterIdController.dispose();
    vehicleNumberController.dispose();
    distanceController.dispose();
    poNumberController.dispose();
    dispatchNotesController.dispose();

    super.dispose();
  }


  Future<void> selectDate({bool isEwayDate = false}) async {
    final today = DateTime.now();

    final currentDate = DateTime(
      today.year,
      today.month,
      today.day,
    );

    final selected = await showDatePicker(
      context: context,
      initialDate: isEwayDate
          ? (ewayBillDate != null &&
          !ewayBillDate!.isBefore(currentDate)
          ? ewayBillDate!
          : currentDate)
          : (invoiceDate.isBefore(currentDate)
          ? currentDate
          : invoiceDate),

      firstDate: currentDate,
      lastDate: DateTime(2100),
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isEwayDate) {
        ewayBillDate = selected;
      } else {
        invoiceDate = selected;
      }
    });
  }


  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // Confirmation popup before invoice generation.
  Future<bool> showInvoiceConfirmation() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),

          title: const Text(
            'Confirm Invoice Generation',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryColor,
              fontSize: 18,
            ),
          ),

          content: const Text(
            'Are you sure you want to generate this invoice?\n\n'
                'Once confirmed, a new invoice number will be generated '
                'and you will proceed to the PDF Preview screen.',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'CANCEL',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'CONFIRM',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    return confirmed == true;
  }

  Future<void> continueToPreview() async {
    if (isLoadingInvoiceData || invoicePrefixError != null) {
      showMessage('Invoice data is not loaded. Please retry.');
      return;
    }
    if (isGenerating) return;

    if (!_formKey.currentState!.validate()) return;

    if (isEwayBillApplicable &&
        ewayBillController.text
            .trim()
            .isEmpty) {
      showMessage('Please enter E-Way Bill Number.');
      return;
    }

    if (invoicePrefix == 'Loading...' ||
        invoicePrefix == 'Prefix not found') {
      showMessage('Invoice prefix is not available. Please try again.');
      await loadInvoicePrefix();
      return;
    }

    // Show confirmation before generating invoice number.
    final confirmed = await showInvoiceConfirmation();

    if (!confirmed || !mounted) return;

    setState(() {
      isGenerating = true;
    });

    try {
      // Generate invoice number only after confirmation.
      final invoiceNumber = await generateInvoiceNumber();

      if (!mounted) return;

      invoiceNumberController.text = invoiceNumber;

      final invoiceDetails = {
        'invoiceNumber': invoiceNumber,

        'invoiceDate': TimestampHelper.dateOnly(invoiceDate),

        'financialYear':
        _invoiceNumberService.getFinancialYear(invoiceDate),

        'placeOfSupply':
        placeOfSupplyController.text.trim(),

        'ewayBill': {
          'applicable': isEwayBillApplicable,

          'number': isEwayBillApplicable
              ? ewayBillController.text.trim()
              : '',

          'date': isEwayBillApplicable
              ? ewayBillDate?.toIso8601String()
              : null,

          'transporterName':
          transporterNameController.text.trim(),

          'transporterId':
          transporterIdController.text.trim(),

          'vehicleNumber':
          vehicleNumberController.text.trim(),

          'transportMode': transportMode,

          'distanceKm':
          double.tryParse(distanceController.text.trim()) ?? 0,
        },

        'purchaseOrderNumber':
        poNumberController.text.trim(),

        'dispatchNotes':
        dispatchNotesController.text.trim(),
      };

      final result = {
        'customer': widget.customer,

        // Complete invoice calculation data
        'invoiceSummary': widget.invoiceSummary,

        // Invoice details + Advance Payment data
        'invoiceDetails': {
          ...invoiceDetails,

          'isAdvancePaymentEnabled':
          widget.invoiceSummary['isAdvancePaymentEnabled'] ?? false,

          'advancePerBattery':
          widget.invoiceSummary['advancePerBattery'] ?? 0.0,

          'totalBatteryQuantity':
          widget.invoiceSummary['totalBatteryQuantity'] ?? 0,

          'totalAdvancePayment':
          widget.invoiceSummary['totalAdvancePayment'] ?? 0.0,

          'balancePayable':
          widget.invoiceSummary['balancePayable'] ?? 0.0,
        },
      };

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              InvoicePdfPreviewScreen(
                invoiceData: result,
              ),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('INVOICE GENERATION FAILED: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      showMessage('Invoice number generation failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          isGenerating = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: primaryColor,
      ),
    );
  }

  Widget loadingScreen() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: primaryColor,
          ),
          SizedBox(height: 16),
          Text(
            'Loading Invoice Details...',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Please wait while data is being fetched.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget invoiceLoadingError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to load Invoice Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              invoicePrefixError ?? 'Please try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: isLoadingInvoiceData
                  ? null
                  : loadInvoicePrefix,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        title: const Text(
          'INVOICE DETAILS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),

      body: SafeArea(
        top: false,
        bottom: true,

        child: isLoadingInvoiceData
            ? loadingScreen()
            : invoicePrefixError != null
            ? invoiceLoadingError()
            : Form(
          key: _formKey,

          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const SizedBox(height: 10),

                const Center(
                  child: Text(
                    'Invoice Creation - Step 5 of 6',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                const LinearProgressIndicator(
                  value: 5 / 6,
                  color: Color(0xFF16A36A),
                ),

                const SizedBox(height: 16),

                sectionTitle('Invoice Information'),

                const SizedBox(height: 12),

                invoiceNumberCard(),

                const SizedBox(height: 16),

                dateField(
                  label: 'Invoice Date',
                  value: formatDate(invoiceDate),
                  onTap: () => selectDate(),
                ),

                const SizedBox(height: 16),

                textField(
                  controller: placeOfSupplyController,
                  label: 'Place of Supply',
                  hint: 'Enter Place of Supply',
                  required: true,
                ),

                const SizedBox(height: 24),

                sectionTitle('E-Way Bill Details'),

                const SizedBox(height: 12),

                ewayBillCard(),

                if (isEwayBillApplicable) ...[
                  const SizedBox(height: 16),

                  textField(
                    controller: ewayBillController,
                    label: 'E-Way Bill Number',
                    hint: 'Enter E-Way Bill Number',
                    required: true,
                  ),

                  const SizedBox(height: 16),

                  transportModeDropdown(),

                  const SizedBox(height: 16),
                ],

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 54,

                  child: ElevatedButton(
                    onPressed: (isGenerating || isLoadingInvoiceData)
                        ? null
                        : continueToPreview,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),

                    child: isGenerating
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : const Text(
                      'CONTINUE TO PDF PREVIEW',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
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

  Widget invoiceNumberCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.shade200),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            'INVOICE NUMBER',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Generated automatically on Continue',
            style: TextStyle(
              color: Colors.green,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            invoiceNumberController.text.isEmpty
                ? '$invoicePrefix$lastInvoiceNumber'
                : invoiceNumberController.text,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget ewayBillCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),

      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,

        title: const Text(
          'E-Way Bill Applicable?',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),

        subtitle: const Text(
          'Enable if an E-Way Bill is required for this invoice.',
        ),

        value: isEwayBillApplicable,
        activeColor: primaryColor,

        onChanged: (value) {
          setState(() {
            isEwayBillApplicable = value;
          });
        },
      ),
    );
  }

  Widget transportModeDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 4,
      ),

      decoration: cardDecoration(),

      child: DropdownButtonFormField<String>(
        value: transportMode,

        decoration: const InputDecoration(
          labelText: 'Transport Mode',
          border: InputBorder.none,
        ),

        items: const [
          DropdownMenuItem(value: 'Road', child: Text('Road')),
          DropdownMenuItem(value: 'Rail', child: Text('Rail')),
          DropdownMenuItem(value: 'Air', child: Text('Air')),
          DropdownMenuItem(value: 'Ship', child: Text('Ship')),
        ],

        onChanged: (value) {
          if (value != null) {
            setState(() {
              transportMode = value;
            });
          }
        },
      ),
    );
  }

  Widget dateField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,

      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),

        child: Row(
          children: [

            const Icon(
              Icons.calendar_month,
              color: primaryColor,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(Icons.edit_calendar),
          ],
        ),
      ),
    );
  }

  Widget textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool required = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 4,
      ),

      decoration: cardDecoration(),

      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,

        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: InputBorder.none,
        ),

        validator: required
            ? (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }
          return null;
        }
            : null,
      ),
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey.shade200),
    );
  }
}

// Keeps invoice date as a serializable ISO date string.
class TimestampHelper {
  static String dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day)
        .toIso8601String();
  }
}

// Generate invoice number using Firestore prefix and counter.
Future<String> generateInvoiceNumber() async {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final DocumentReference<Map<String, dynamic>> counterRef =
  firestore.collection('invoice_counters').doc('26-27');

  try {
    return await firestore.runTransaction<String>((transaction) async {
      final snapshot = await transaction.get(counterRef);

      if (!snapshot.exists) {
        throw Exception(
          'Firestore document invoice_counters/26-27 does not exist.',
        );
      }

      final data = snapshot.data();

      if (data == null) {
        throw Exception('Invoice counter document is empty.');
      }

      final String prefix = (data['prefix'] ?? '').toString().trim();

      if (prefix.isEmpty) {
        throw Exception('prefix field is missing or empty.');
      }

      // Number और String, दोनों formats संभालेगा।
      final int? lastNumber =
      int.tryParse(data['lastNumber']?.toString() ?? '');

      if (lastNumber == null) {
        throw Exception(
          'lastNumber field is missing or is not a valid number.',
        );
      }

      final int nextNumber = lastNumber + 1;
      final String invoiceNumber = '$prefix$nextNumber';

      transaction.update(counterRef, {
        'lastNumber': nextNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return invoiceNumber;
    });
  } on FirebaseException catch (e) {
    debugPrint('FIREBASE ERROR CODE: ${e.code}');
    debugPrint('FIREBASE ERROR MESSAGE: ${e.message}');
    rethrow;
  } catch (e, stackTrace) {
    debugPrint('INVOICE NUMBER ERROR: $e');
    debugPrintStack(stackTrace: stackTrace);
    rethrow;
  }
}
