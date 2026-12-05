
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../config/company_config.dart';

class InvoiceFooter {
  static Future<pw.Widget> build() async {
    final signatureBytes = await rootBundle.load(
      'assets/images/authorized_signature.png',
    );

    final stampBytes = await rootBundle.load(
      'assets/images/company_stamp.png',
    );

    final signature = pw.MemoryImage(
      signatureBytes.buffer.asUint8List(),
    );

    final stamp = pw.MemoryImage(
      stampBytes.buffer.asUint8List(),
    );

    const navyBlue = PdfColor.fromInt(0xFF343B87);
    const lightBlue = PdfColor.fromInt(0xFFE9EEF9);
    const borderColor = PdfColor.fromInt(0xFFD9DDE7);
    const textColor = PdfColor.fromInt(0xFF292B3D);
    const headingColor = PdfColor.fromInt(0xFF31527C);

    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        // BANK DETAILS + SIGNATURE SECTION
        pw.Container(
          height: 88,
          width: double.infinity,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
              color: borderColor,
              width: 0.7,
            ),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // LEFT: BANK DETAILS
              pw.Expanded(
                flex: 6,
                child: pw.Container(
                  color: lightBlue,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BANK DETAILS',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: headingColor,
                        ),
                      ),

                      pw.SizedBox(height: 3),

                      _bankRow(
                        'A/C Holder',
                        CompanyConfig.accountHolder,
                      ),

                      _bankRow(
                        'Bank',
                        CompanyConfig.bankName,
                      ),

                      _bankRow(
                        'A/C No.',
                        CompanyConfig.accountNumber,
                      ),

                      _bankRow(
                        'Branch',
                        CompanyConfig.branch,
                      ),

                      _bankRow(
                        'IFSC',
                        CompanyConfig.ifsc,
                      ),
                    ],
                  ),
                ),
              ),

              // RIGHT: SIGNATURE + STAMP
              pw.Expanded(
                flex: 4,
                child: pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      left: pw.BorderSide(
                        color: borderColor,
                        width: 0.7,
                      ),
                    ),
                  ),
                  child: pw.Stack(
                    alignment: pw.Alignment.center,
                    children: [
                      // Company name
                      pw.Positioned(
                        top: 4,
                        left: 0,
                        right: 0,
                        child: pw.Text(
                          'FOR JUPITOUS POWERTECH LLP',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),

                      // Company stamp
                      pw.Positioned(
                        top: 17,
                        right: 18,
                        child: pw.Image(
                          stamp,
                          height: 65,
                          width: 65,
                          fit: pw.BoxFit.contain,
                        ),
                      ),

                      // Authorized signature
                      pw.Positioned(
                        top: 25,
                        left: 3,
                        right: 3,
                        child: pw.Center(
                          child: pw.Image(
                            signature,
                            height: 38,
                            width: 110,
                            fit: pw.BoxFit.contain,
                          ),
                        ),
                      ),

                      // Authorized signature text
                      pw.Positioned(
                        bottom: 4,
                        left: 0,
                        right: 0,
                        child: pw.Text(
                          'Authorized Signatory & Stamp',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 7,
                            fontWeight: pw.FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // BOTTOM BLUE FOOTER BAR
        pw.SizedBox(height: 4),

        pw.Container(
          width: double.infinity,
          height: 20,
          padding: const pw.EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 4,
          ),
          color: navyBlue,
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                CompanyConfig.website,
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),

              pw.Text(
                CompanyConfig.footerTerms,
                style: pw.TextStyle(
                  fontSize: 7,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // BANK DETAILS ROW
  static pw.Widget _bankRow(
      String label,
      String value,
      ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 65,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF292B3D),
              ),
            ),
          ),

          pw.SizedBox(
            width: 8,
            child: pw.Text(
              ':',
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF292B3D),
              ),
            ),
          ),

          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColor.fromInt(0xFF292B3D),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
