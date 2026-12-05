
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

class InvoiceTaxSummary {
  static pw.Widget build({
    required double taxableAmount,
    required String placeOfSupply,
    double gstRate = 18,
    double? amountChargeable,
  }) {
    // Supplier is registered in Uttar Pradesh.
    final state = placeOfSupply.toLowerCase().trim();

    final isUP = state.contains('uttar pradesh') ||
        state == 'up' ||
        state.startsWith('09-') ||
        state.startsWith('09 ');

    final cgst = isUP ? taxableAmount * (gstRate / 2) / 100 : 0.0;
    final sgst = isUP ? taxableAmount * (gstRate / 2) / 100 : 0.0;
    final igst = isUP ? 0.0 : taxableAmount * gstRate / 100;

    final totalTax = cgst + sgst + igst;
    final beforeRoundOff = taxableAmount + totalTax;

    // ALWAYS ROUND UP
    final grandTotal = beforeRoundOff.ceilToDouble();

    // ROUND OFF WILL ALWAYS BE POSITIVE
    final roundOff = grandTotal - beforeRoundOff;

    // Amount Chargeable:
    // Advance enabled = Balance Payable
    // Advance disabled = Grand Total
    final finalAmountChargeable = amountChargeable ?? grandTotal;

    final rows = <List<String>>[
      ['Taxable Amount', '₹ ${_formatIndian(taxableAmount)}'],
      if (isUP) ...[
        ['CGST @ ${_formatNumber(gstRate / 2)}%', '₹ ${_formatIndian(cgst)}'],
        ['SGST @ ${_formatNumber(gstRate / 2)}%', '₹ ${_formatIndian(sgst)}'],
      ] else ...[
        ['IGST @ ${_formatNumber(gstRate)}%', '₹ ${_formatIndian(igst)}'],
      ],
      [
        'Round Off',
        '₹ ${_formatIndian(roundOff)}',
      ],
    ];

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // LEFT: AMOUNT IN WORDS + DECLARATION
        pw.Expanded(
          flex: 5,
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF1F6F7),
              border: pw.Border.all(
                color: const PdfColor.fromInt(0xFFD9E0E3),
                width: 0.8,
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'AMOUNT CHARGEABLE (IN WORDS)',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFF31527C),
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'INR ${_amountInWords(finalAmountChargeable).toUpperCase()} ONLY.',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromInt(0xFF34495E),
                  ),
                ),
                pw.SizedBox(height: 25),
                pw.Text(
                  'DECLARATION',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFF31527C),
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'We declare that this invoice shows the actual price of the goods described and that all particulars are true and correct.',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    lineSpacing: 3,
                    color: PdfColor.fromInt(0xFF34495E),
                  ),
                ),
              ],
            ),
          ),
        ),

        pw.SizedBox(width: 8),

        // RIGHT: TAX SUMMARY
        pw.Expanded(
          flex: 5,
          child: pw.Column(
            children: [
              pw.Container(
                width: double.infinity,
                height: 20,
                padding: const pw.EdgeInsets.symmetric(vertical: 9),
                color: const PdfColor.fromInt(0xFF42468D),
                alignment: pw.Alignment.center,
                child: pw.Transform.translate(
                  offset: const PdfPoint(0, 5),
                  child: pw.Text(
                    'TAX SUMMARY',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ),

              ...rows.asMap().entries.map((entry) {
                final index = entry.key;
                final row = entry.value;

                final background = index.isEven
                    ? const PdfColor.fromInt(0xFFEEF0FA)
                    : PdfColors.white;

                return _summaryRow(
                  row[0],
                  row[1],
                  background,
                );
              }),

              // GRAND TOTAL
              pw.Container(
                width: double.infinity,
                height: 20,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 9,
                ),
                color: const PdfColor.fromInt(0xFF292D69),
                child: pw.Transform.translate(
                  offset: const PdfPoint(0, 5),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'GRAND TOTAL',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.Text(
                        '₹ ${_formatIndian(grandTotal)}',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _summaryRow(
      String label,
      String value,
      PdfColor background,
      ) {
    return pw.Container(
      width: double.infinity,
      height: 20,
      padding: const pw.EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 9,
      ),
      decoration: pw.BoxDecoration(
        color: background,
        border: pw.Border(
          bottom: const pw.BorderSide(
            color: PdfColor.fromInt(0xFFD5D8E5),
            width: 0.7,
          ),
        ),
      ),
      child: pw.Transform.translate(
        offset: const PdfPoint(0, 5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColor.fromInt(0xFF292B3D),
                ),
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF292B3D),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatIndian(double value) {
    final fixed = value.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    String number = parts[0];

    if (number.length > 3) {
      final lastThree = number.substring(number.length - 3);
      String remaining = number.substring(0, number.length - 3);
      final groups = <String>[];

      while (remaining.length > 2) {
        groups.insert(0, remaining.substring(remaining.length - 2));
        remaining = remaining.substring(0, remaining.length - 2);
      }

      if (remaining.isNotEmpty) {
        groups.insert(0, remaining);
      }

      number = '${groups.join(',')},$lastThree';
    }

    return '${value < 0 ? '-' : ''}$number.${parts[1]}';
  }

  static String _formatNumber(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  static String _amountInWords(double amount) {
    int number = amount.round();

    if (number == 0) return 'Zero Rupees';

    const ones = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine',
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen',
    ];

    const tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety',
    ];

    String twoDigits(int n) {
      if (n < 20) return ones[n];
      return '${tens[n ~/ 10]} ${ones[n % 10]}'.trim();
    }

    String threeDigits(int n) {
      if (n < 100) return twoDigits(n);
      return '${ones[n ~/ 100]} Hundred ${twoDigits(n % 100)}'.trim();
    }

    final parts = <String>[];

    if (number >= 10000000) {
      parts.add('${threeDigits(number ~/ 10000000)} Crore');
      number %= 10000000;
    }

    if (number >= 100000) {
      parts.add('${twoDigits(number ~/ 100000)} Lakh');
      number %= 100000;
    }

    if (number >= 1000) {
      parts.add('${twoDigits(number ~/ 1000)} Thousand');
      number %= 1000;
    }

    if (number > 0) {
      parts.add(threeDigits(number));
    }

    return '${parts.join(' ')} Rupees';
  }
}
