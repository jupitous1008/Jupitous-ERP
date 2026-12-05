
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import 'invoice_tax_summary.dart';

class InvoiceDynamicContent {
  static pw.Widget build(Map<String, dynamic> invoiceData) {
    final data = invoiceData;
    final customer = data['customer'];

    // INVOICE SUMMARY
    final rawSummary = data['invoiceSummary'];

    final Map<String, dynamic> invoiceSummary =
    rawSummary is Map
        ? Map<String, dynamic>.from(rawSummary)
        : {};

    // INVOICE DETAILS
    final rawInvoiceDetails = data['invoiceDetails'];

    final Map<String, dynamic> invoiceDetails =
    rawInvoiceDetails is Map
        ? Map<String, dynamic>.from(rawInvoiceDetails)
        : {};

    // INVOICE NUMBER
    final pdfInvoiceNumber = _value(
      invoiceDetails['invoiceNumber'] ??
          data['invoice_number'] ??
          data['invoiceNumber'],
    );

    // INVOICE DATE
    final pdfInvoiceDate = _formatDate(
      invoiceDetails['invoiceDate'] ??
          data['invoice_date'] ??
          data['invoiceDate'],
    );

    // E-WAY BILL DETAILS
    final rawEwayBill = invoiceDetails['ewayBill'];

    final Map<String, dynamic> ewayBillDetails =
    rawEwayBill is Map
        ? Map<String, dynamic>.from(rawEwayBill)
        : {};

    final pdfTransportMode = _value(
      ewayBillDetails['transportMode'] ??
          invoiceDetails['transportMode'] ??
          data['transport_mode'],
    );

    final ewayBillNumber = _value(
      ewayBillDetails['number'] ??
          invoiceDetails['eWayBillNo'] ??
          invoiceDetails['ewayBillNo'] ??
          data['e_way_bill_no'],
    );

    final pdfEWayBillNumber =
    ewayBillNumber.isEmpty ? 'N/A' : ewayBillNumber;

    // PLACE OF SUPPLY
    final isShippingSameAsBilling =
    _isShippingSameAsBilling(customer);

    final placeOfSupply = _value(
      data['placeOfSupply'] ??
          _customerValue(
            customer,
            'placeOfSupply',
            fallback: isShippingSameAsBilling
                ? _customerValue(customer, 'state')
                : _customerValue(
              customer,
              'shippingState',
              fallback: _customerValue(customer, 'state'),
            ),
          ),
    );

    // INVOICE ITEMS
    final incomingItems =
        invoiceSummary['products'] ??
            invoiceSummary['items'] ??
            data['products'];

    final discountPercentage = _toDouble(
      invoiceSummary['discountPercentage'] ??
          invoiceSummary['discountPercent'],
    );

    final List<Map<String, dynamic>> items = [];

    if (incomingItems is List) {
      for (final rawItem in incomingItems) {
        if (rawItem is! Map) continue;

        final item = Map<String, dynamic>.from(rawItem);

        final capacity = _toCapacity(
          item['capacity'] ??
              item['capacity_ah'] ??
              item['ah'] ??
              item['modelName'] ??
              item['model_name'] ??
              item['model'],
        );

        final quantity = _toDouble(item['quantity']);

        final basePrice = _toDouble(
          item['basePrice'] ?? item['rate'],
        );

        final itemDiscountPercentage = _toDouble(
          item['discountPercentage'] ??
              item['discountPercent'] ??
              discountPercentage,
        );

        final existingTotal =
            item['totalAmountWithoutGst'] ??
                item['baseTotal'] ??
                item['total'] ??
                item['amount'];

        final baseTotal = existingTotal != null
            ? _toDouble(existingTotal)
            : basePrice * quantity;

        final discountAmount =
            baseTotal * itemDiscountPercentage / 100;

        final totalAmount = baseTotal - discountAmount;

        final netRate = quantity > 0
            ? totalAmount / quantity
            : 0.0;

        final description = _getProductDescription(
          capacity,
          item['modelName'] ??
              item['model_name'] ??
              item['model'],
        );

        items.add({
          'description': description,
          'model': description,
          'hsnCode': '85072000',
          'quantity': quantity,
          'rate': basePrice,
          'discountAmount': discountAmount,
          'discountPercentage': itemDiscountPercentage,
          'afterDiscountPrice': netRate,
          'totalAmountWithoutGst': totalAmount,
          'capacity': capacity,
        });
      }
    }

    // SORT PRODUCTS
    items.sort((a, b) {
      return _toDouble(b['capacity'])
          .compareTo(_toDouble(a['capacity']));
    });

    // TOTAL QUANTITY
    final totalQuantity = items.fold<double>(
      0,
          (sum, item) => sum + _toDouble(item['quantity']),
    );

    // DISCOUNT COLUMN
    final bool showDiscountColumn = items.any(
          (item) => _toDouble(item['discountPercentage']) > 0,
    );

    // TAXABLE AMOUNT
    final taxableTotal = items.fold<double>(
      0,
          (sum, item) =>
      sum + _toDouble(item['totalAmountWithoutGst']),
    );

    // GST CALCULATION
    final double pdfGstRate =
    _toDouble(invoiceSummary['gstRate']) == 0
        ? 18
        : _toDouble(invoiceSummary['gstRate']);

    final double gstAmount =
    invoiceSummary['gstAmount'] != null
        ? _toDouble(invoiceSummary['gstAmount'])
        : invoiceSummary['gst_total'] != null
        ? _toDouble(invoiceSummary['gst_total'])
        : taxableTotal * pdfGstRate / 100;

    // TOTAL INCLUDING GST BEFORE ROUND OFF
    final double beforeRoundOff = taxableTotal + gstAmount;

    // ALWAYS ROUND UP TO NEXT RUPEE
    final double grandTotal = beforeRoundOff.ceilToDouble();

    // ROUND OFF WILL ALWAYS BE POSITIVE
    final double roundOff = grandTotal - beforeRoundOff;

    final double calculatedInvoiceTotal = grandTotal;

    // ADVANCE PAYMENT DETAILS
    final bool isAdvancePaymentEnabled =
        invoiceSummary['isAdvancePaymentEnabled'] == true ||
            invoiceSummary['advancePaymentEnabled'] == true ||
            data['isAdvancePaymentEnabled'] == true ||
            data['advancePaymentEnabled'] == true;

    final double advancePerBattery = _toDouble(
      invoiceSummary['advancePerBattery'] ??
          invoiceSummary['advancePrice'] ??
          invoiceSummary['advanceAmountPerBattery'] ??
          data['advancePerBattery'],
    );

    final double suppliedBatteryQuantity = _toDouble(
      invoiceSummary['totalBatteryQuantity'] ??
          invoiceSummary['totalQuantity'] ??
          data['totalBatteryQuantity'],
    );

    final double advanceBatteryQuantity =
    suppliedBatteryQuantity > 0
        ? suppliedBatteryQuantity
        : totalQuantity;

    final double suppliedAdvanceAmount = _toDouble(
      invoiceSummary['totalAdvancePayment'] ??
          invoiceSummary['advancePaymentAmount'] ??
          data['totalAdvancePayment'],
    );

    final double advancePaymentAmount =
    isAdvancePaymentEnabled
        ? suppliedAdvanceAmount > 0
        ? suppliedAdvanceAmount
        : advancePerBattery * advanceBatteryQuantity
        : 0;

    final double balancePayable =
    calculatedInvoiceTotal - advancePaymentAmount < 0
        ? 0
        : calculatedInvoiceTotal - advancePaymentAmount;

    // BILL TO ADDRESS
    final billToAddress = _joinAddressParts([
      _customerValue(customer, 'address'),
      _customerValue(customer, 'city'),
      _customerValue(customer, 'district'),
      _customerValue(customer, 'state'),
      _customerValue(customer, 'pincode'),
    ]);

    // SHIPPING ADDRESS
    final shipToAddress = isShippingSameAsBilling
        ? billToAddress
        : _joinAddressParts([
      _customerValue(
        customer,
        'shippingAddress',
        fallback: _customerValue(customer, 'address'),
      ),
      _customerValue(
        customer,
        'shippingCity',
        fallback: _customerValue(customer, 'city'),
      ),
      _customerValue(
        customer,
        'shippingDistrict',
        fallback: _customerValue(customer, 'district'),
      ),
      _customerValue(
        customer,
        'shippingState',
        fallback: _customerValue(customer, 'state'),
      ),
      _customerValue(
        customer,
        'shippingPincode',
        fallback: _customerValue(customer, 'pincode'),
      ),
    ]);

    // BILL TO ROWS
    final billToRows = <List<String>>[
      ['Name', _customerValue(customer, 'name')],
      ['Address', billToAddress],
      ['Mobile', _customerValue(customer, 'mobile')],
      [
        'GSTIN',
        _customerValue(
          customer,
          'gstin',
          fallback: 'URP (Unregistered)',
        ),
      ],
    ];

    // SHIP TO ROWS
    final shipToRows = <List<String>>[
      ['Name', _customerValue(customer, 'name')],
      ['Address', shipToAddress],
      ['Mobile', _customerValue(customer, 'mobile')],
      [
        'GSTIN',
        _customerValue(
          customer,
          'gstin',
          fallback: 'URP (Unregistered)',
        ),
      ],
    ];

    // MAIN PDF CONTENT
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.SizedBox(height: 2),

        // INVOICE DETAILS + BILL TO + SHIP TO
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 30,
              child: _detailsPanel(
                'INVOICE DETAILS',
                [
                  ['Invoice No.', pdfInvoiceNumber],
                  ['Invoice Date', pdfInvoiceDate],
                  ['Place of Supply', placeOfSupply],
                  [
                    'Reverse Charge',
                    _value(invoiceDetails['reverseCharge'] ?? 'No'),
                  ],
                  [
                    'Payment Terms',
                    _value(invoiceDetails['paymentTerms'] ?? 'Immediate'),
                  ],
                  ['Transport Mode', pdfTransportMode],
                  ['E-Way Bill No.', pdfEWayBillNumber],
                ],
              ),
            ),
            pw.SizedBox(width: 4),
            pw.Expanded(
              flex: 35,
              child: _detailsPanel('BILL TO', billToRows),
            ),
            pw.SizedBox(width: 4),
            pw.Expanded(
              flex: 35,
              child: _detailsPanel('SHIP TO', shipToRows),
            ),
          ],
        ),

        pw.SizedBox(height: 6),

        // PRODUCT TABLE
        pw.Table(
          border: pw.TableBorder.all(
            color: const PdfColor.fromInt(0xFFD5D8E5),
            width: 0.5,
          ),
          columnWidths: showDiscountColumn
              ? {
            0: const pw.FlexColumnWidth(0.60),
            1: const pw.FlexColumnWidth(3.65),
            2: const pw.FlexColumnWidth(1.30),
            3: const pw.FlexColumnWidth(0.80),
            4: const pw.FlexColumnWidth(1.40),
            5: const pw.FlexColumnWidth(0.90),
            6: const pw.FlexColumnWidth(1.40),
            7: const pw.FlexColumnWidth(1.65),
          }
              : {
            0: const pw.FlexColumnWidth(0.60),
            1: const pw.FlexColumnWidth(3.90),
            2: const pw.FlexColumnWidth(1.40),
            3: const pw.FlexColumnWidth(0.85),
            4: const pw.FlexColumnWidth(1.50),
            5: const pw.FlexColumnWidth(1.50),
            6: const pw.FlexColumnWidth(1.75),
          },
          children: [
            // TABLE HEADER
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF292D69),
              ),
              children: [
                _newHeader('S.No'),
                _newHeader('MODEL'),
                _newHeader('HSN/SAC'),
                _newHeader('QTY'),
                _newHeader('RATE\n(₹)'),
                if (showDiscountColumn)
                  _newHeader('DISC.\n(%)'),
                _newHeader('NET RATE\n(₹)'),
                _newHeader('TOTAL\nWITHOUT GST\n(₹)'),
              ],
            ),

            // PRODUCT ROWS
            ...items.asMap().entries.map((entry) {
              final item = entry.value;

              final qty = _toDouble(item['quantity']);
              final rate = _toDouble(item['rate']);
              final discount =
              _toDouble(item['discountPercentage']);
              final afterDiscount =
              _toDouble(item['afterDiscountPrice']);
              final totalAmount =
              _toDouble(item['totalAmountWithoutGst']);
              final description = _value(item['description']);

              return pw.TableRow(
                children: [
                  _newCell('${entry.key + 1}', PdfColors.white),
                  _newCell(
                    description,
                    const PdfColor.fromInt(0xFFFFF2CC),
                    leftAlign: true,
                  ),
                  _newCell(
                    '85072000',
                    const PdfColor.fromInt(0xFFFFF2CC),
                  ),
                  _newCell(
                    _formatNumber(qty),
                    const PdfColor.fromInt(0xFFFFF2CC),
                  ),
                  _newCell(
                    _formatIndian(rate, decimals: 0),
                    const PdfColor.fromInt(0xFFFFF2CC),
                  ),
                  if (showDiscountColumn)
                    _newCell(
                      '${_formatNumber(discount)}%',
                      const PdfColor.fromInt(0xFFF0F5E9),
                    ),
                  _newCell(
                    _formatIndian(afterDiscount),
                    const PdfColor.fromInt(0xFFF0F5E9),
                  ),
                  _newCell(
                    _formatIndian(totalAmount),
                    const PdfColor.fromInt(0xFFF0F5E9),
                  ),
                ],
              );
            }),

            // TOTAL ROW
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFEEF0FA),
              ),
              children: [
                _totalCell(''),
                _totalCell('TOTAL', leftAlign: true),
                _totalCell(''),
                _totalCell(_formatNumber(totalQuantity)),
                _totalCell(''),
                if (showDiscountColumn) _totalCell(''),
                _totalCell(''),
                _totalCell(_formatIndian(taxableTotal)),
              ],
            ),
          ],
        ),

        // TAX SUMMARY
        pw.SizedBox(height: 5),

        InvoiceTaxSummary.build(
          taxableAmount: taxableTotal,
          placeOfSupply: placeOfSupply,
          gstRate: pdfGstRate,
          amountChargeable: isAdvancePaymentEnabled
              ? balancePayable
              : grandTotal,
        ),

        // ADVANCE PAYMENT SUMMARY
        if (isAdvancePaymentEnabled) ...[
          pw.SizedBox(height: 5),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 5,
            ),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFEEF0FA),
              border: pw.Border(
                left: pw.BorderSide(
                  color: PdfColor.fromInt(0xFF0B2C5D),
                  width: 2,
                ),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  'PAYMENT SUMMARY',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFF0B2C5D),
                  ),
                ),
                pw.SizedBox(height: 3),

                // GRAND TOTAL - SLIGHTLY LARGER
                _paymentRow(
                  'GRAND TOTAL',
                  '₹ ${_formatIndian(calculatedInvoiceTotal)}',
                  fontSize: 8.5,
                ),

                pw.SizedBox(height: 2),

                // ADVANCE PAYMENT RECEIVED - SLIGHTLY LARGER
                _paymentRow(
                  'Advance Payment Received (-)',
                  '₹ ${_formatIndian(advancePaymentAmount)}',
                  color: const PdfColor.fromInt(0xFF16803C),
                  fontSize: 8.5,
                ),

                pw.Divider(
                  color: const PdfColor.fromInt(0xFFB8C0D0),
                  height: 5,
                ),

                _paymentRow(
                  'BALANCE PAYABLE',
                  '₹ ${_formatIndian(balancePayable)}',
                  color: const PdfColor.fromInt(0xFF0B2C5D),
                  valueColor: const PdfColor.fromInt(0xFF16803C),
                  fontSize: 10,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // PAYMENT SUMMARY ROW
  static pw.Widget _paymentRow(
      String label,
      String value, {
        PdfColor color = PdfColors.black,
        PdfColor? valueColor,
        double fontSize = 7,
      }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
            color: valueColor ?? color,
          ),
        ),
      ],
    );
  }

  // PRODUCT MODEL DESCRIPTION
  static String _getProductDescription(
      int capacity,
      dynamic modelValue,
      ) {
    switch (capacity) {
      case 150:
        return 'JPTT-1500L 150AH 36M (with packing)';
      case 170:
        return 'JPTT-1700L 170AH 36M (with packing)';
      case 200:
        return 'JPTT-2000L 200AH 36M (with packing)';
      case 230:
        return 'JPTT-2300L 230AH 36M (with packing)';
      case 250:
        return 'JPTT-2500L 250AH 42M (with packing)';
      default:
        final model = modelValue?.toString().trim() ?? '';
        return model.isEmpty ? 'JPTT' : model;
    }
  }


  // DETAILS PANEL

  static pw.Widget _detailsPanel(
      String title,
      List<List<String>> rows,
      ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(
            vertical: 3,
            horizontal: 2,
          ),
          alignment: pw.Alignment.center,
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xFF42468D),
          ),
          child: pw.Text(
            title,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 6.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Table(
          border: pw.TableBorder.all(
            color: const PdfColor.fromInt(0xFF9DA3B4),
            width: 0.5,
          ),
          columnWidths: {
            0: const pw.FlexColumnWidth(1.0),
            1: const pw.FlexColumnWidth(1.5),
          },
          children: rows.map((row) {
            final isInvoiceDetailsPanel =
                title == 'INVOICE DETAILS';

            final isAddressRow = row[0] == 'Address';

            final labelBackground =
            (isInvoiceDetailsPanel || isAddressRow)
                ? const PdfColor.fromInt(0xFFEEF0FA)
                : PdfColors.white;

            return pw.TableRow(
              verticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                // LEFT LABEL: FULL HEIGHT LIGHT BLUE
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  color: labelBackground,
                  alignment: pw.Alignment.topLeft,
                  child: pw.Text(
                    row[0],
                    style: const pw.TextStyle(
                      fontSize: 6,
                      color: PdfColor.fromInt(0xFF292B3D),
                    ),
                  ),
                ),

                // RIGHT VALUE: ALWAYS WHITE
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  color: PdfColors.white,
                  alignment: pw.Alignment.topLeft,
                  child: pw.Text(
                    row[1],
                    style: const pw.TextStyle(
                      fontSize: 6,
                      color: PdfColor.fromInt(0xFF292B3D),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }



  // PRODUCT TABLE HEADER
  static pw.Widget _newHeader(String value) {
    return pw.Container(
      height: 25,
      padding: const pw.EdgeInsets.symmetric(
        vertical: 2,
        horizontal: 2,
      ),
      alignment: pw.Alignment.center,
      child: pw.Text(
        value,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 6,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  // PRODUCT TABLE CELL
  static pw.Widget _newCell(
      String value,
      PdfColor background, {
        bool leftAlign = false,
      }) {
    return pw.Container(
      height: 20,
      width: double.infinity,
      color: background,
      alignment: leftAlign
          ? pw.Alignment.centerLeft
          : pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(
        vertical: 2,
        horizontal: 3,
      ),
      child: pw.Text(
        value,
        textAlign: leftAlign
            ? pw.TextAlign.left
            : pw.TextAlign.center,
        style: const pw.TextStyle(
          fontSize: 7,
          color: PdfColor.fromInt(0xFF292B3D),
        ),
      ),
    );
  }

  // TOTAL ROW CELL
  static pw.Widget _totalCell(
      String value, {
        bool leftAlign = false,
      }) {
    return pw.Container(
      height: 20,
      padding: const pw.EdgeInsets.symmetric(
        vertical: 2,
        horizontal: 3,
      ),
      alignment: leftAlign
          ? pw.Alignment.centerLeft
          : pw.Alignment.center,
      child: pw.Text(
        value,
        textAlign: leftAlign
            ? pw.TextAlign.left
            : pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 7,
          fontWeight: pw.FontWeight.bold,
          fontStyle: leftAlign
              ? pw.FontStyle.italic
              : pw.FontStyle.normal,
          color: const PdfColor.fromInt(0xFF292D69),
        ),
      ),
    );
  }

  // SAFE DOUBLE CONVERSION
  static double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
      value.toString().replaceAll(',', ''),
    ) ??
        0;
  }

  // SAFE STRING CONVERSION
  static String _value(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  // JOIN ADDRESS PARTS
  static String _joinAddressParts(List<String> parts) {
    return parts
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toSet()
        .join(', ');
  }

  // CHECK SHIPPING SAME AS BILLING
  static bool _isShippingSameAsBilling(dynamic customer) {
    if (customer == null) return true;

    dynamic value;

    if (customer is Map) {
      value = customer['isShippingSameAsBilling'];
    } else {
      try {
        value = customer.isShippingSameAsBilling;
      } catch (_) {
        value = null;
      }
    }

    if (value == null) return true;
    if (value is bool) return value;

    return value.toString().toLowerCase() == 'true';
  }

  // INDIAN NUMBER FORMATTING
  static String _formatIndian(
      double value, {
        int decimals = 2,
      }) {
    final fixed = value.toStringAsFixed(decimals);
    final parts = fixed.split('.');

    String integerPart = parts[0];

    final isNegative = integerPart.startsWith('-');

    if (isNegative) {
      integerPart = integerPart.substring(1);
    }

    if (integerPart.length > 3) {
      final lastThree =
      integerPart.substring(integerPart.length - 3);

      String remaining =
      integerPart.substring(0, integerPart.length - 3);

      final groups = <String>[];

      while (remaining.length > 2) {
        groups.insert(
          0,
          remaining.substring(remaining.length - 2),
        );

        remaining =
            remaining.substring(0, remaining.length - 2);
      }

      if (remaining.isNotEmpty) {
        groups.insert(0, remaining);
      }

      integerPart = '${groups.join(',')},$lastThree';
    }

    final formattedInteger =
        '${isNegative ? '-' : ''}$integerPart';

    if (decimals == 0) {
      return formattedInteger;
    }

    return '$formattedInteger.${parts[1]}';
  }

  // QUANTITY FORMATTING
  static String _formatNumber(double value) {
    return value == value.toInt().toDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  // DATE FORMATTING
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

  // CUSTOMER DETAILS
  // Supports Map and CustomerDetails object
  static String _customerValue(
      dynamic customer,
      String key, {
        String fallback = '',
      }) {
    if (customer == null) return fallback;

    dynamic value;

    if (customer is Map) {
      value = customer[key];
    } else {
      try {
        switch (key) {
          case 'name':
            value = customer.name;
            break;
          case 'mobile':
            value = customer.mobile;
            break;
          case 'address':
            value = customer.address;
            break;
          case 'city':
            value = customer.city;
            break;
          case 'district':
            value = customer.district;
            break;
          case 'state':
            value = customer.state;
            break;
          case 'stateCode':
            value = customer.stateCode;
            break;
          case 'pincode':
            value = customer.pincode;
            break;
          case 'gstin':
            value = customer.gstin;
            break;
          case 'placeOfSupply':
            value = customer.placeOfSupply;
            break;
          case 'shippingAddress':
            value = customer.shippingAddress;
            break;
          case 'shippingCity':
            value = customer.shippingCity;
            break;
          case 'shippingDistrict':
            value = customer.shippingDistrict;
            break;
          case 'shippingState':
            value = customer.shippingState;
            break;
          case 'shippingStateCode':
            value = customer.shippingStateCode;
            break;
          case 'shippingPincode':
            value = customer.shippingPincode;
            break;
          case 'isShippingSameAsBilling':
            value = customer.isShippingSameAsBilling;
            break;
        }
      } catch (_) {
        value = null;
      }
    }

    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  // CAPACITY CONVERSION
  static int _toCapacity(dynamic value) {
    if (value == null) return 0;

    final text = value.toString().toUpperCase();
    final match = RegExp(r'(\d{3})').firstMatch(text);

    if (match != null) {
      final capacity =
          int.tryParse(match.group(1) ?? '') ?? 0;

      if ([150, 170, 200, 230, 250].contains(capacity)) {
        return capacity;
      }
    }

    return 0;
  }
}
