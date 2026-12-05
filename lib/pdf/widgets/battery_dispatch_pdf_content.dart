
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

class BatteryDispatchPdfContent {
  static pw.Widget build(Map<String, dynamic> invoiceData) {
    final customerName =
        invoiceData['customerName']?.toString() ??
            _customerName(invoiceData['customer']);

    final invoiceDetails = invoiceData['invoiceDetails'];

    final invoiceNumber =
        invoiceData['invoiceNumber']?.toString() ??
            (invoiceDetails is Map
                ? invoiceDetails['invoiceNumber']?.toString()
                : null) ??
            '';

    final dispatchDate = _formatDate(
      invoiceData['dispatchDate'] ??
          (invoiceDetails is Map
              ? invoiceDetails['invoiceDate']
              : null) ??
          invoiceData['invoice_date'] ??
          invoiceData['invoiceDate'],
    );

    final groups = _getBatteryGroups(invoiceData);

    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(
          color: PdfColor.fromInt(0xFF182A5C),
        ),
        children: [
          _headerCell('S.NO'),
          _headerCell('MODEL'),
          _headerCell('SERIAL NUMBERS'),
          _headerCell('QTY'),
        ],
      ),
    ];

    int totalBatteries = 0;

    for (int i = 0; i < groups.length; i++) {
      final group = groups[i];

      final serialNumbers =
      List<String>.from(group['serialNumbers'] as List);

      final quantity = serialNumbers.length;
      totalBatteries += quantity;

      final serialText = _compressSerialNumbers(serialNumbers);

      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: i.isEven
                ? const PdfColor.fromInt(0xFFF0F3F8)
                : PdfColors.white,
          ),
          children: [
            _cell('${i + 1}'),
            _cell(_getDisplayModel(group)),
            _cell(serialText),
            _cell(quantity.toString()),
          ],
        ),
      );
    }

    if (groups.isEmpty) {
      rows.add(
        pw.TableRow(
          children: [
            _cell('-'),
            _cell('-'),
            _cell('No Serial Numbers Found'),
            _cell('0'),
          ],
        ),
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 15),

        pw.Container(
          width: double.infinity,
          color: const PdfColor.fromInt(0xFFEAF0F8),
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            'CUSTOMER DETAILS',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFF182A5C),
            ),
          ),
        ),

        pw.SizedBox(height: 8),

        _detailRow('Customer Name', customerName),
        _detailRow('Invoice Number', invoiceNumber),
        _detailRow('Dispatch Date', dispatchDate),

        pw.SizedBox(height: 18),

        pw.Text(
          'BATTERY SERIAL NUMBER DETAILS',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: const PdfColor.fromInt(0xFF182A5C),
          ),
        ),

        pw.SizedBox(height: 8),

        pw.Table(
          border: pw.TableBorder.all(
            color: PdfColors.grey400,
            width: 0.6,
          ),
          columnWidths: {
            0: const pw.FlexColumnWidth(0.7),
            1: const pw.FlexColumnWidth(2.2),
            2: const pw.FlexColumnWidth(3.2),
            3: const pw.FlexColumnWidth(0.7),
          },
          children: rows,
        ),

        pw.SizedBox(height: 15),

        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'TOTAL BATTERIES: $totalBatteries',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFF182A5C),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // GET BATTERY GROUPS
  // SORT: HIGHER AH TO LOWER AH
  // ==========================================

  static List<Map<String, dynamic>> _getBatteryGroups(
      Map<String, dynamic> invoiceData,
      ) {
    final summary = invoiceData['invoiceSummary'];

    final rawItems =
        invoiceData['scannedItems'] ??
            (summary is Map ? summary['scannedItems'] : null) ??
            invoiceData['items'];

    if (rawItems is! List) return [];

    final Map<String, Map<String, dynamic>> grouped = {};

    for (final raw in rawItems) {
      if (raw is! Map) continue;

      final item = Map<String, dynamic>.from(raw);

      final model = (
          item['model_name'] ??
              item['modelName'] ??
              item['model'] ??
              'Model Not Available'
      ).toString().trim();

      final ah = (
          item['capacity_ah'] ??
              item['ah'] ??
              item['batteryAh'] ??
              ''
      ).toString().trim();

      final serial = (
          item['serial_number'] ??
              item['serialNumber'] ??
              item['barcode'] ??
              ''
      ).toString().trim();

      if (serial.isEmpty) continue;

      final key = '$model|||$ah';

      grouped.putIfAbsent(
        key,
            () => {
          'model': model,
          'ah': ah,
          'serialNumbers': <String>[],
        },
      );

      final serials =
      grouped[key]!['serialNumbers'] as List<String>;

      if (!serials.contains(serial)) {
        serials.add(serial);
      }
    }

    final result = grouped.values.toList();

    // ==========================================
    // SORT MODELS BY AH - DESCENDING
    // 250, 230, 200, 170, 150
    // ==========================================

    result.sort((a, b) {
      final capacityA = _toCapacity(a['ah']);
      final capacityB = _toCapacity(b['ah']);

      final capacityCompare =
      capacityB.compareTo(capacityA);

      if (capacityCompare != 0) {
        return capacityCompare;
      }

      return a['model']
          .toString()
          .compareTo(b['model'].toString());
    });

    // ==========================================
    // SORT SERIAL NUMBERS WITHIN EACH MODEL
    // ==========================================

    for (final group in result) {
      final serials =
      group['serialNumbers'] as List<String>;

      serials.sort(_compareSerialNumbers);
    }

    return result;
  }

  // ==========================================
  // SERIAL NUMBER SORTING
  // ==========================================

  static int _compareSerialNumbers(String a, String b) {
    final regex = RegExp(r'^(.*?)(\d+)$');

    final matchA = regex.firstMatch(a);
    final matchB = regex.firstMatch(b);

    if (matchA != null && matchB != null) {
      final prefixA = matchA.group(1)!;
      final prefixB = matchB.group(1)!;

      final prefixCompare = prefixA.compareTo(prefixB);

      if (prefixCompare != 0) {
        return prefixCompare;
      }

      final numberA = int.tryParse(matchA.group(2)!) ?? 0;
      final numberB = int.tryParse(matchB.group(2)!) ?? 0;

      return numberA.compareTo(numberB);
    }

    return a.compareTo(b);
  }

  // ==========================================
  // COMPRESS SERIAL NUMBERS INTO RANGES
  // ==========================================

  static String _compressSerialNumbers(List<String> serials) {
    if (serials.isEmpty) return '-';

    final Map<String, List<int>> groups = {};
    final List<String> nonNumeric = [];

    for (final serial in serials.toSet()) {
      final match = RegExp(r'^(.*?)(\d+)$').firstMatch(serial);

      if (match == null) {
        nonNumeric.add(serial);
        continue;
      }

      final prefix = match.group(1)!;
      final digits = match.group(2)!;
      final key = '$prefix|||${digits.length}';

      groups.putIfAbsent(key, () => []);
      groups[key]!.add(int.parse(digits));
    }

    final List<String> result = [];

    for (final entry in groups.entries) {
      final parts = entry.key.split('|||');
      final prefix = parts[0];
      final width = int.parse(parts[1]);

      final numbers = entry.value.toSet().toList()..sort();

      int start = numbers.first;
      int previous = numbers.first;

      for (int i = 1; i <= numbers.length; i++) {
        if (i < numbers.length &&
            numbers[i] == previous + 1) {
          previous = numbers[i];
          continue;
        }

        final startText =
        start.toString().padLeft(width, '0');

        final endText =
        previous.toString().padLeft(width, '0');

        if (start == previous) {
          result.add('$prefix$startText');
        } else {
          result.add('$prefix$startText - $prefix$endText');
        }

        if (i < numbers.length) {
          start = numbers[i];
          previous = numbers[i];
        }
      }
    }

    result.addAll(nonNumeric);

    // Sort the final serial ranges consistently.
    result.sort((a, b) {
      return _compareSerialNumbers(
        _serialStartValue(a),
        _serialStartValue(b),
      );
    });

    return result.join(',  ');
  }

  // ==========================================
  // GET START SERIAL FROM A RANGE
  // ==========================================

  static String _serialStartValue(String value) {
    final parts = value.split(' - ');
    return parts.first.trim();
  }

  // ==========================================
  // CAPACITY CONVERSION
  // ==========================================

  static int _toCapacity(dynamic value) {
    if (value == null) return 0;

    final text = value.toString().toUpperCase();

    final match = RegExp(r'(\d{3})').firstMatch(text);

    if (match != null) {
      final capacity = int.tryParse(match.group(1) ?? '') ?? 0;

      if ([150, 170, 200, 230, 250].contains(capacity)) {
        return capacity;
      }
    }

    return 0;
  }

  // ==========================================
  // CUSTOMER NAME
  // ==========================================

  static String _customerName(dynamic customer) {
    if (customer is Map) {
      return customer['name']?.toString() ?? '';
    }

    try {
      return customer.name?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  // ==========================================
  // HEADER CELL
  // ==========================================

  static pw.Widget _headerCell(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(
        value,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  // ==========================================
  // TABLE CELL
  // ==========================================

  static pw.Widget _cell(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(
        value,
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(fontSize: 8),
      ),
    );
  }

  // ==========================================
  // CUSTOMER DETAIL ROW
  // ==========================================

  static pw.Widget _detailRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text(':  '),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
// DATE FORMATTING
// Same format as Tax Invoice: dd-MM-yyyy
// ==========================================

  static String _formatDate(dynamic date) {
    if (date == null) return '';

    if (date is DateTime) {
      return '${date.day.toString().padLeft(2, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.year}';
    }

    final dateString = date.toString();

    final parsedDate = DateTime.tryParse(dateString);

    if (parsedDate != null) {
      return '${parsedDate.day.toString().padLeft(2, '0')}-'
          '${parsedDate.month.toString().padLeft(2, '0')}-'
          '${parsedDate.year}';
    }

    return dateString;
  }

  // ==========================================
  // DISPLAY MODEL NAME
  // ==========================================

  static String _getDisplayModel(
      Map<String, dynamic> group,
      ) {
    final model = group['model'].toString().trim();
    final ah = _toCapacity(group['ah']);

    switch (ah) {
      case 150:
        return 'JPTT-1500L 150AH 36M';

      case 170:
        return 'JPTT-1700L 170AH 36M';

      case 200:
        return 'JPTT-2000L 200AH 36M';

      case 230:
        return 'JPTT-2300L 230AH 36M';

      case 250:
        return 'JPTT-2500L 250AH 42M';

      default:
        return model.isEmpty || model == 'Model Not Available'
            ? 'JPTT'
            : model;
    }
  }
}
