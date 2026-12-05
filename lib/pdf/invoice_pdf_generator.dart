
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import 'widgets/invoice_header.dart';
import 'widgets/invoice_footer.dart';
import 'widgets/invoice_dynamic_content.dart';
import 'widgets/battery_dispatch_pdf_content.dart';

class InvoicePdfGenerator {
  // --------------------------------------------------
  // LOAD PDF FONTS
  // --------------------------------------------------
  static Future<pw.ThemeData> _loadPdfTheme() async {
    final regularData = await rootBundle.load(
      'assets/fonts/Roboto-Regular.ttf',
    );

    final boldData = await rootBundle.load(
      'assets/fonts/Roboto-Bold.ttf',
    );

    final regularFont = pw.Font.ttf(regularData);
    final boldFont = pw.Font.ttf(boldData);

    return pw.ThemeData.withFont(
      base: regularFont,
      bold: boldFont,
      fontFallback: [regularFont],
    );
  }

  // --------------------------------------------------
  // PAGE MARGINS
  // --------------------------------------------------
  static const pw.EdgeInsets _pageMargins =
  pw.EdgeInsets.only(
    top: 10,
    left: 18,
    right: 18,
    bottom: 10,
  );

  // --------------------------------------------------
  // ADD TAX INVOICE AS A SINGLE A4 PAGE
  // --------------------------------------------------
  static Future<void> _addInvoicePage(
      pw.Document pdf,
      Map<String, dynamic> invoiceData,
      ) async {
    final header = await InvoiceHeader.build();

    final footer = await InvoiceFooter.build();

    final content = InvoiceDynamicContent.build(invoiceData);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: _pageMargins,
        build: (context) {
          return pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              header,

              pw.SizedBox(height: 5),

              content,

              pw.SizedBox(height: 5),

              footer,
            ],
          );
        },
      ),
    );
  }

  // --------------------------------------------------
  // ADD BATTERY DISPATCH RECORD
  // SEPARATE PAGE(S)
  // --------------------------------------------------
  static Future<void> _addDispatchPage(
      pw.Document pdf,
      Map<String, dynamic> invoiceData,
      ) async {
    final dispatchHeader = await InvoiceHeader.build(
      title: 'BATTERY DISPATCH RECORD',
    );

    final dispatchContent =
    BatteryDispatchPdfContent.build(invoiceData);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: _pageMargins,
        header: (context) => dispatchHeader,
        build: (context) => [
          dispatchContent,
        ],
      ),
    );
  }

  // --------------------------------------------------
  // GENERATE BOTH:
  // 1. TAX INVOICE
  // 2. BATTERY DISPATCH RECORD
  // --------------------------------------------------
  static Future<Uint8List> generateCombined(
      Map<String, dynamic> invoiceData,
      ) async {
    try {
      final pdf = pw.Document(
        theme: await _loadPdfTheme(),
      );

      // First page: Tax Invoice
      await _addInvoicePage(
        pdf,
        invoiceData,
      );

      // Separate page(s): Battery Dispatch Record
      await _addDispatchPage(
        pdf,
        invoiceData,
      );

      return await pdf.save();
    } catch (e, stackTrace) {
      // PDF generation error
      // debugPrint('PDF GENERATION ERROR: $e');
      // debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // --------------------------------------------------
  // GENERATE ONLY TAX INVOICE
  // --------------------------------------------------
  static Future<Uint8List> generate(
      Map<String, dynamic> invoiceData,
      ) async {
    final pdf = pw.Document(
      theme: await _loadPdfTheme(),
    );

    await _addInvoicePage(
      pdf,
      invoiceData,
    );

    return await pdf.save();
  }

  // --------------------------------------------------
  // GENERATE ONLY BATTERY DISPATCH RECORD
  // --------------------------------------------------
  static Future<Uint8List> generateDispatchRecord(
      Map<String, dynamic> invoiceData,
      ) async {
    final pdf = pw.Document(
      theme: await _loadPdfTheme(),
    );

    await _addDispatchPage(
      pdf,
      invoiceData,
    );

    return await pdf.save();
  }
}
