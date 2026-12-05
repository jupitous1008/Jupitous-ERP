
import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../pdf/invoice_pdf_generator.dart';

class InvoicePdfPreviewScreen extends StatefulWidget {
  final Map<String, dynamic> invoiceData;

  const InvoicePdfPreviewScreen({
    super.key,
    required this.invoiceData,
  });

  @override
  State<InvoicePdfPreviewScreen> createState() =>
      _InvoicePdfPreviewScreenState();
}

class _InvoicePdfPreviewScreenState
    extends State<InvoicePdfPreviewScreen> {

  late Future<Uint8List> invoicePdfFuture;
  late Future<Uint8List> dispatchPdfFuture;

  bool isProcessing = false;

  // PDF successfully generated flag
  bool isInvoicePdfGenerated = false;

  // Double back press tracking
  DateTime? lastBackPressed;

  final FirebaseFirestore firestore =
      FirebaseFirestore.instance;

  String get invoiceNumber {
    return widget.invoiceData['invoiceDetails']?['invoiceNumber']
        ?.toString() ??
        'Invoice';
  }

  String get safeFileName {
    return invoiceNumber
        .replaceAll(RegExp(r'[^a-zA-Z0-9\_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  String get invoicePdfFileName {
    return '${safeFileName}_Invoice.pdf';
  }

  String get dispatchPdfFileName {
    return '${safeFileName}_Dispatch.pdf';
  }

  @override
  void initState() {
    super.initState();

    invoicePdfFuture = generateInvoiceAndDeductStock();

    dispatchPdfFuture =
        InvoicePdfGenerator.generateDispatchRecord(
          widget.invoiceData,
        );
  }

  // --------------------------------------------------
  // ANDROID DOUBLE BACK TO EXIT
  // --------------------------------------------------

  void handleBackPress() {
    // PDF is not ready yet.
    if (!isInvoicePdfGenerated) {
      showMessage('Please wait until PDF generation is complete.');
      return;
    }

    // Do not exit while print/share is running.
    if (isProcessing) {
      showMessage('Please wait until the current process is complete.');
      return;
    }

    final now = DateTime.now();

    if (lastBackPressed == null ||
        now.difference(lastBackPressed!) >
            const Duration(seconds: 2)) {

      lastBackPressed = now;

      showMessage('Press back again to exit app');

      return;
    }

    // Second back press within 2 seconds.
    SystemNavigator.pop();
  }

  // --------------------------------------------------
  // GENERATE INVOICE PDF AND THEN DEDUCT STOCK
  // --------------------------------------------------

  Future<Uint8List> generateInvoiceAndDeductStock() async {

    // First generate PDF.
    final pdfBytes =
    await InvoicePdfGenerator.generate(widget.invoiceData);

    // Only after successful PDF generation, deduct stock.
    await deductBatteryStock();

    // Mark PDF generation and stock update as completed.
    if (mounted) {
      setState(() {
        isInvoicePdfGenerated = true;
      });
    }

    return pdfBytes;
  }

  // --------------------------------------------------
  // NORMALIZE CAPACITY
  // Example: 150 AH -> 150_AH
  // --------------------------------------------------

  String normalizeCapacityForStock(dynamic capacity) {
    final value = capacity.toString().trim().toUpperCase();

    final match = RegExp(r'(\d+)').firstMatch(value);

    if (match == null) {
      throw Exception('Invalid battery capacity: $capacity');
    }

    return '${match.group(1)}_AH';
  }

  // --------------------------------------------------
  // DEDUCT STOCK USING FIRESTORE TRANSACTION
  // --------------------------------------------------

  Future<void> deductBatteryStock() async {

    if (invoiceNumber.trim().isEmpty ||
        invoiceNumber == 'Invoice') {
      throw Exception('Invoice number is missing.');
    }

    final summary =
    widget.invoiceData['invoiceSummary']
    as Map<String, dynamic>?;

    if (summary == null) {
      throw Exception('Invoice product summary is missing.');
    }

    final products = summary['products'];

    if (products is! List || products.isEmpty) {
      throw Exception('No invoice products found.');
    }

    // Collect capacity-wise quantities.
    final Map<String, int> quantities = {};

    for (final product in products) {

      if (product is! Map) {
        throw Exception('Invalid product information.');
      }

      final capacity = normalizeCapacityForStock(
        product['capacity'] ?? '',
      );

      final quantity = int.tryParse(
        product['quantity']?.toString() ?? '',
      ) ??
          0;

      if (quantity <= 0) {
        throw Exception('Invalid quantity for $capacity.');
      }

      quantities[capacity] =
          (quantities[capacity] ?? 0) + quantity;
    }

    if (quantities.isEmpty) {
      throw Exception('No valid battery quantities found.');
    }

    // Encode invoice number for Firestore document ID.
    final encodedInvoiceId = base64Url
        .encode(utf8.encode(invoiceNumber))
        .replaceAll('=', '');

    final deductionRef = firestore
        .collection('stock_invoice_deductions')
        .doc(encodedInvoiceId);

    await firestore.runTransaction((transaction) async {

      // Check whether this invoice was already deducted.
      final deductionSnapshot =
      await transaction.get(deductionRef);

      if (deductionSnapshot.exists) {
        // Already deducted. Do not deduct again.
        return;
      }

      // Read every stock document before writing anything.
      final Map<String, DocumentReference> stockRefs = {};
      final Map<String, DocumentSnapshot> stockSnapshots = {};

      for (final entry in quantities.entries) {

        final stockRef = firestore
            .collection('battery_stock')
            .doc(entry.key);

        stockRefs[entry.key] = stockRef;

        stockSnapshots[entry.key] =
        await transaction.get(stockRef);
      }

      // Validate all stock before making any changes.
      for (final entry in quantities.entries) {

        final capacity = entry.key;
        final requiredQuantity = entry.value;

        final snapshot = stockSnapshots[capacity]!;

        if (!snapshot.exists) {
          throw Exception('Stock document not found: $capacity');
        }

        final data = snapshot.data() as Map<String, dynamic>;

        final availableStock =
        (data['available_stock'] as num?)?.toInt();

        if (availableStock == null) {
          throw Exception(
            'available_stock is missing in $capacity.',
          );
        }

        if (availableStock < requiredQuantity) {
          throw Exception(
            'Insufficient stock for $capacity. '
                'Available: $availableStock, '
                'Required: $requiredQuantity.',
          );
        }
      }

      // All validations passed. Now update stock.
      for (final entry in quantities.entries) {

        final capacity = entry.key;
        final requiredQuantity = entry.value;

        final snapshot = stockSnapshots[capacity]!;
        final data = snapshot.data() as Map<String, dynamic>;

        final availableStock =
        (data['available_stock'] as num).toInt();

        transaction.update(
          stockRefs[capacity]!,
          {
            'available_stock': availableStock - requiredQuantity,
            'updated_at': FieldValue.serverTimestamp(),
          },
        );
      }

      // Save deduction record to prevent duplicate deduction.
      transaction.set(deductionRef, {
        'invoice_number': invoiceNumber,
        'quantities': quantities,
        'created_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // --------------------------------------------------
  // PRINT TAX INVOICE
  // --------------------------------------------------

  Future<void> printInvoice(Uint8List pdfBytes) async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: invoicePdfFileName,
      );
    } catch (e) {
      showMessage('Unable to print Invoice: $e');
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // PRINT DISPATCH RECORD
  // --------------------------------------------------

  Future<void> printDispatch(Uint8List pdfBytes) async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: dispatchPdfFileName,
      );
    } catch (e) {
      showMessage('Unable to print Dispatch Record: $e');
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // SHARE TAX INVOICE
  // --------------------------------------------------

  Future<void> shareInvoice(Uint8List pdfBytes) async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: invoicePdfFileName,
      );
    } catch (e) {
      showMessage('Unable to share Invoice: $e');
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // SHARE DISPATCH RECORD
  // --------------------------------------------------

  Future<void> shareDispatch(Uint8List pdfBytes) async {
    if (isProcessing) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: dispatchPdfFileName,
      );
    } catch (e) {
      showMessage('Unable to share Dispatch Record: $e');
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // SNACKBAR
  // --------------------------------------------------

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // --------------------------------------------------
  // BUTTON DESIGN
  // --------------------------------------------------

  Widget actionButton({
    required String title,
    required IconData icon,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: isProcessing ? null : onPressed,
        icon: Icon(icon),
        label: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MAIN UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;

        handleBackPress();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),

        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text(
            'INVOICE PDF PREVIEW',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),

        body: FutureBuilder<Uint8List>(
          future: invoicePdfFuture,
          builder: (context, snapshot) {

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Generating PDF and updating stock...'),
                  ],
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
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
                        'Invoice could not be completed.',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isInvoicePdfGenerated = false;
                            lastBackPressed = null;
                            invoicePdfFuture =
                                generateInvoiceAndDeductStock();
                          });
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: Text(
                  'Invoice PDF could not be generated.',
                ),
              );
            }

            final invoiceBytes = snapshot.data!;

            return Column(
              children: [

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16, 10, 16, 12,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Invoice PDF Created Successfully',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: const LinearProgressIndicator(
                          value: 1.0,
                          minHeight: 6,
                          color: Color(0xFF16A36A),
                        ),
                      ),
                    ],
                  ),
                ),

                // TAX INVOICE PREVIEW
                Expanded(
                  child: PdfPreview(
                    build: (format) async => invoiceBytes,
                    pdfFileName: invoicePdfFileName,
                    allowPrinting: false,
                    allowSharing: false,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    useActions: false,
                  ),
                ),

                // BOTTOM ACTION BUTTONS
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, -2),
                      ),
                    ],
                  ),

                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16, 10, 16, 12,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          if (isProcessing) ...[
                            const LinearProgressIndicator(),
                            const SizedBox(height: 10),
                          ],

                          actionButton(
                            title: 'PRINT TAX INVOICE',
                            icon: Icons.print,
                            color: const Color(0xFF172B4D),
                            onPressed: () {
                              printInvoice(invoiceBytes);
                            },
                          ),

                          const SizedBox(height: 8),

                          actionButton(
                            title: 'SHARE TAX INVOICE',
                            icon: Icons.receipt_long,
                            color: const Color(0xFF128C7E),
                            onPressed: () {
                              shareInvoice(invoiceBytes);
                            },
                          ),

                          const SizedBox(height: 8),

                          actionButton(
                            title: 'SHARE DISPATCH RECORD',
                            icon: Icons.local_shipping,
                            color: const Color(0xFF315DA8),
                            onPressed: () async {
                              if (isProcessing) return;

                              try {
                                final dispatchBytes =
                                await dispatchPdfFuture;

                                if (!mounted) return;

                                await shareDispatch(dispatchBytes);
                              } catch (e) {
                                showMessage(
                                  'Unable to generate Dispatch PDF: $e',
                                );
                              }
                            },
                          ),

                          const SizedBox(height: 8),

                          actionButton(
                            title: 'PRINT DISPATCH RECORD',
                            icon: Icons.print_outlined,
                            color: const Color(0xFF596579),
                            onPressed: () async {
                              if (isProcessing) return;

                              try {
                                final dispatchBytes =
                                await dispatchPdfFuture;

                                if (!mounted) return;

                                await printDispatch(dispatchBytes);
                              } catch (e) {
                                showMessage(
                                  'Unable to generate Dispatch PDF: $e',
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
