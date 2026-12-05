
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import '../../config/company_config.dart';

class InvoiceHeader {
  static Future<pw.Widget> build({
    String title = 'TAX INVOICE',
  }) async {
    pw.MemoryImage? logo;

    String? phoneSvg;
    String? globeSvg;
    String? emailSvg;
    String? locationSvg;

    // Load Company Logo
    try {
      final logoBytes = await rootBundle.load(
        'assets/images/jupitous_logo.png',
      );

      logo = pw.MemoryImage(
        logoBytes.buffer.asUint8List(),
      );
    } catch (e) {
      logo = null;
    }

    // Load SVG Icons
    try {
      phoneSvg = await rootBundle.loadString(
        'assets/icons/phone_icon.svg',
      );
    } catch (e) {
      phoneSvg = null;
    }

    try {
      globeSvg = await rootBundle.loadString(
        'assets/icons/website_icon.svg',
      );
    } catch (e) {
      globeSvg = null;
    }

    try {
      emailSvg = await rootBundle.loadString(
        'assets/icons/email_icon.svg',
      );
    } catch (e) {
      emailSvg = null;
    }

    try {
      locationSvg = await rootBundle.loadString(
        'assets/icons/location_icon.svg',
      );
    } catch (e) {
      locationSvg = null;
    }

    final phoneIcon = _svgIcon(phoneSvg);
    final globeIcon = _svgIcon(globeSvg);
    final emailIcon = _svgIcon(emailSvg);
    final locationIcon = _svgIcon(locationSvg);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        // Top Green Line
        pw.Container(
          height: 2,
          color: PdfColor.fromHex('#77A943'),
        ),

        pw.SizedBox(height: 3),

        // Company Information
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // LEFT SIDE - Company Details
            pw.Expanded(
              flex: 1,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (logo != null)
                    pw.Image(
                      logo,
                      width: 125,
                      height: 36,
                      fit: pw.BoxFit.contain,
                    )
                  else
                    pw.SizedBox(height: 36),

                  pw.SizedBox(height: 3),

                  pw.Text(
                    CompanyConfig.companyName,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#182a5c'),
                    ),
                  ),

                  pw.SizedBox(height: 2),

                  pw.Text(
                    'BATTERIES | INVERTERS | SOLAR PANELS',
                    style: pw.TextStyle(
                      fontSize: 7.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#182a5c'),
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(width: 8),

            // RIGHT SIDE - GST & PAN Details
            pw.Expanded(
              flex: 1,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _infoRow('GSTIN', CompanyConfig.gstin),
                  _infoRow('PAN', CompanyConfig.pan),
                  _infoRow('State', CompanyConfig.state),
                  _infoRow('State Code', CompanyConfig.stateCode),
                ],
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 3),

        // Divider
        pw.Divider(
          thickness: 0.6,
          color: PdfColors.grey600,
        ),

        pw.SizedBox(height: 3),

        // Phone & Website
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: _contactRow(
                phoneIcon,
                CompanyConfig.phone,
              ),
            ),

            pw.SizedBox(width: 8),

            pw.Expanded(
              child: _contactRow(
                globeIcon,
                CompanyConfig.website,
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 4),

        // Email & Company Address
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: _contactRow(
                emailIcon,
                CompanyConfig.email,
              ),
            ),

            pw.SizedBox(width: 8),

            pw.Expanded(
              child: _contactRow(
                locationIcon,
                CompanyConfig.address,
              ),
            ),
          ],
        ),

        pw.SizedBox(height: 3),

        // Bottom Blue Title Bar
        pw.Container(
          height: 18,
          width: double.infinity,
          color: PdfColor.fromHex('#182a5c'),
          child: pw.Center(
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Convert SVG String into PDF Widget
  static pw.Widget _svgIcon(String? svg) {
    if (svg == null || svg.isEmpty) {
      return pw.SizedBox(width: 10, height: 10);
    }

    return pw.SvgImage(
      svg: svg,
      width: 10,
      height: 10,
    );
  }

  // GST / PAN / State Information Row
  static pw.Widget _infoRow(
      String label,
      String value,
      ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 48,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#182a5c'),
              ),
            ),
          ),

          pw.SizedBox(
            width: 5,
            child: pw.Text(
              ':',
              style: pw.TextStyle(
                fontSize: 7.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#182a5c'),
              ),
            ),
          ),

          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 7.5,
                color: PdfColor.fromHex('#182a5c'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Contact Information Row with SVG Icon
  static pw.Widget _contactRow(
      pw.Widget icon,
      String value,
      ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 11,
          height: 11,
          child: icon,
        ),

        pw.SizedBox(width: 3),

        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 7.5,
              color: PdfColor.fromHex('#182a5c'),
            ),
          ),
        ),
      ],
    );
  }
}
