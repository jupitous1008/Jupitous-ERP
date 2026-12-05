
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'distributor_price_calculator_screen.dart';

import 'invoice_product_summary_screen.dart';
import '../../services/product_price_service.dart';
import 'stock_dashboard_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late final MobileScannerController controller;
  final ProductPriceService _priceService = ProductPriceService();

  String? scannedSerial;
  int? scannedCapacity;

  bool isProcessing = false;
  bool isAdding = false;
  bool isRestarting = false;

  final List<Map<String, dynamic>> addedProducts = [];

  static const Map<String, int> capacityMapping = {
    'C': 150,
    'J': 170,
    'D': 200,
    'E': 230,
    'F': 250,
  };

  @override
  void initState() {
    super.initState();

    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      detectionTimeoutMs: 500,
      formats: const [
        BarcodeFormat.qrCode,
        BarcodeFormat.code128,
        BarcodeFormat.code39,
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
      ],
    );
  }

  // Get battery capacity from 4th character.
  int? getCapacityFromBarcode(String barcode) {
    if (barcode.length < 4) {
      return null;
    }

    final capacityCode = barcode[3].toUpperCase();

    return capacityMapping[capacityCode];
  }

  // Model name will be mapped here once the barcode/model
  // mapping is confirmed.
  String? getModelFromBarcode(String barcode) {
    return null;
  }

  // Show message.
  void showMessage(
      String message, {
        bool isError = false,
      }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Resume scanner.
  Future<void> resumeScanner() async {
    if (!mounted || isRestarting) return;

    isRestarting = true;

    try {
      await Future.delayed(
        const Duration(milliseconds: 300),
      );

      if (!mounted) return;

      await controller.start();

      if (!mounted) return;

      setState(() {
        isProcessing = false;
      });
    } catch (e) {
      if (mounted) {
        showMessage(
          'Scanner restart failed: $e',
          isError: true,
        );
      }
    } finally {
      isRestarting = false;
    }
  }

  // Handle invalid barcode.
  Future<void> handleDetectedInvalidBarcode(
      String message,
      ) async {
    try {
      await controller.stop();

      if (!mounted) return;

      showMessage(message, isError: true);

      await resumeScanner();
    } catch (e) {
      if (mounted) {
        showMessage(
          'Camera error: $e',
          isError: true,
        );
      }
    }
  }

  // Barcode detection.

  Future<void> onDetect(BarcodeCapture capture) async {
    if (isProcessing || isAdding || isRestarting) {
      return;
    }

    String? code;
    bool invalidJplBarcode = false;

    // Only accept JUPITOUS barcodes with valid characters.
    final RegExp validBarcodePattern =
    RegExp(r'^JPL[CJDEF][A-Z0-9]+$');

    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();

      debugPrint('----------------------------');
      debugPrint('BARCODE FORMAT: ${barcode.format}');
      debugPrint('SCANNED RAW VALUE: $rawValue');
      debugPrint('----------------------------');

      if (rawValue == null || rawValue.isEmpty) {
        continue;
      }

      final value = rawValue.toUpperCase();

      // Ignore barcodes that do not belong to JUPITOUS.
      if (!value.startsWith('JPL')) {
        continue;
      }

      // Reject special characters, spaces and invalid capacity codes.
      if (!validBarcodePattern.hasMatch(value)) {
        invalidJplBarcode = true;
        continue;
      }

      code = value;
      break;
    }

    // No valid JPL barcode found.
    if (code == null) {
      if (invalidJplBarcode) {
        setState(() {
          isProcessing = true;
        });

        await handleDetectedInvalidBarcode(
          'Barcode read incorrectly! Please scan again.',
        );
      }
      return;
    }

    setState(() {
      isProcessing = true;
    });

    // Detect capacity.
    final capacity = getCapacityFromBarcode(code);

    if (capacity == null) {
      await handleDetectedInvalidBarcode(
        'Invalid Capacity Code: ${code[3]}',
      );
      return;
    }

    try {
      await controller.stop();

      if (!mounted) return;

      setState(() {
        scannedSerial = code;
        scannedCapacity = capacity;
      });
    } catch (e) {
      if (mounted) {
        showMessage(
          'Scanner error: $e',
          isError: true,
        );
      }
    }
  }

  // Add product to list.
  Future<void> addProduct() async {
    if (scannedSerial == null ||
        scannedCapacity == null ||
        isAdding) {
      return;
    }

    final serial = scannedSerial!.trim();
    final capacity = scannedCapacity!;
    final modelName = getModelFromBarcode(serial);

    // Duplicate check.
    final alreadyAdded = addedProducts.any(
          (item) => item['serial_number'] == serial,
    );

    if (alreadyAdded) {
      showMessage(
        'This Serial Number is already added.',
        isError: true,
      );

      setState(() {
        scannedSerial = null;
        scannedCapacity = null;
        isProcessing = true;
      });

      await resumeScanner();
      return;
    }

    setState(() {
      isAdding = true;
    });

    // Complete scanned product data.
    final productData = <String, dynamic>{
      'serial_number': serial,
      'barcode': serial,
      'model_name': modelName,
      'capacity_ah': capacity,
      'scanned_at': DateTime.now().toIso8601String(),
    };

    setState(() {
      addedProducts.add(productData);

      scannedSerial = null;
      scannedCapacity = null;
    });

    showMessage('Product added successfully!');

    await resumeScanner();

    if (mounted) {
      setState(() {
        isAdding = false;
      });
    }
  }

  // Delete battery with confirmation.
  Future<void> deleteProduct(String serial) async {
    final confirmDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Battery?'),
          content: Text(
            'Are you sure you want to delete battery $serial?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );

    if (confirmDelete != true || !mounted) return;

    setState(() {
      addedProducts.removeWhere(
            (item) => item['serial_number'] == serial,
      );
    });

    showMessage('Battery deleted successfully!');
  }

  // Scan next product.
  Future<void> scanAgain() async {
    if (isAdding || isRestarting) return;

    setState(() {
      scannedSerial = null;
      scannedCapacity = null;
      isProcessing = true;
    });

    await resumeScanner();
  }

  // Navigate to summary screen.
  Future<void> goToNextScreen() async {
    if (addedProducts.isEmpty) {
      showMessage(
        'Please scan at least one battery.',
        isError: true,
      );
      return;
    }

    if (isAdding || isProcessing) return;

    setState(() {
      isProcessing = true;
    });

    try {
      await controller.stop();

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => InvoiceProductSummaryScreen(
            scannedItems: addedProducts
                .map((item) => Map<String, dynamic>.from(item))
                .toList(),
          ),
        ),
      );

      if (!mounted) return;

      await resumeScanner();
    } catch (e) {
      if (mounted) {
        showMessage(
          'Navigation error: $e',
          isError: true,
        );
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'PRODUCT SCANNER',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),


        actions: [
          // Battery Stock Dashboard
          IconButton(
            tooltip: 'Battery Stock',
            icon: const Icon(
              Icons.inventory_2_outlined,
              color: Colors.white,
              size: 27,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StockDashboardScreen(),
                ),
              );
            },
          ),

          // Existing Price Calculator
          IconButton(
            tooltip: 'Price Calculator',
            icon: const Icon(
              Icons.calculate_outlined,
              color: Colors.white,
              size: 27,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                  const DistributorPriceCalculatorScreen(),
                ),
              );
            },
          ),
        ],

      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cameraHeight = (constraints.maxHeight * 0.38)
                .clamp(170.0, 300.0)
                .toDouble();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'SCAN PRODUCT BARCODE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF142D4E),
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Place product barcode inside scanner frame',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 16),

                  // Scanner camera.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: cameraHeight,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: controller,
                            onDetect: onDetect,
                          ),

                          if (scannedSerial != null)
                            Container(
                              color: Colors.transparent,
                              child: Center(
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF16A34A),
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 15,
                                        spreadRadius: 2,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Color(0xFF16A34A),
                                    size: 58,
                                  ),
                                ),
                              ),
                            ),

                          if (isRestarting)
                            Container(
                              color: Colors.black.withOpacity(0.35),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Scanned product details.
                  _panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SCANNED SERIAL NUMBER',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(height: 10),

                        SelectableText(
                          scannedSerial ?? 'Waiting for barcode scan...',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF142D4E),
                          ),
                        ),

                        if (scannedCapacity != null) ...[
                          const SizedBox(height: 12),
                          const Divider(),

                          const Text(
                            'BATTERY CAPACITY',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            '$scannedCapacity AH',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Total count.
                  _panel(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL BATTERIES ADDED',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF142D4E),
                          ),
                        ),

                        Text(
                          '${addedProducts.length}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF142D4E),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Add product button.
                  if (scannedSerial != null) ...[
                    const SizedBox(height: 14),

                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: isAdding ? null : addProduct,
                        icon: const Icon(Icons.add),
                        label: Text(
                          isAdding ? 'ADDING...' : 'ADD PRODUCT',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF142D4E),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],

                  // Added battery list.
                  if (addedProducts.isNotEmpty) ...[
                    const SizedBox(height: 14),

                    _panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ADDED PRODUCT DETAILS',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF142D4E),
                            ),
                          ),

                          const SizedBox(height: 10),

                          ...addedProducts.reversed.map((item) {
                            final serial =
                            item['serial_number'].toString();

                            final capacity =
                            item['capacity_ah'].toString();

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 20,
                                  ),

                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        SelectableText(
                                          serial,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),

                                        const SizedBox(height: 3),

                                        Text(
                                          '$capacity AH',
                                          style: const TextStyle(
                                            color: Colors.green,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  IconButton(
                                    onPressed: isAdding
                                        ? null
                                        : () => deleteProduct(serial),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Delete Battery',
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Scan next button.
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: isAdding || isRestarting
                          ? null
                          : scanAgain,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('SCAN NEXT PRODUCT'),
                    ),
                  ),

                  // Next screen button.
                  if (addedProducts.isNotEmpty) ...[
                    const SizedBox(height: 12),

                    SizedBox(
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: isAdding || isProcessing
                            ? null
                            : goToNextScreen,
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(
                          'NEXT — ${addedProducts.length} BATTERIES',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // Reusable panel.
  Widget _panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE0E5EB),
        ),
      ),
      child: child,
    );
  }
}
