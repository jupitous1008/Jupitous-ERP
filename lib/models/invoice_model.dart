
class InvoiceModel {
  final int? id;

  // Invoice identification
  final String invoiceNumber;
  final DateTime invoiceDate;

  // Customer details
  final int? customerId;
  final String customerName;
  final String? customerAddress;
  final String? customerPhone;
  final String? customerGstin;

  // GST and place of supply
  final String? customerState;
  final String? customerStateCode;
  final String? placeOfSupply;

  // Invoice status: draft, final, cancelled
  final String status;

  // Invoice amount details
  final double subtotal;
  final double discountTotal;
  final double taxableTotal;

  // GST amounts
  final double cgst;
  final double sgst;
  final double igst;

  // Final amount
  final double roundOff;
  final double grandTotal;

  // Additional invoice details
  final bool reverseCharge;
  final String? paymentTerms;
  final String? transportMode;
  final String? ewayBillNumber;

  // Created date
  final DateTime? createdAt;

  const InvoiceModel({
    this.id,
    required this.invoiceNumber,
    required this.invoiceDate,
    this.customerId,
    required this.customerName,
    this.customerAddress,
    this.customerPhone,
    this.customerGstin,
    this.customerState,
    this.customerStateCode,
    this.placeOfSupply,
    this.status = 'draft',
    this.subtotal = 0.0,
    this.discountTotal = 0.0,
    this.taxableTotal = 0.0,
    this.cgst = 0.0,
    this.sgst = 0.0,
    this.igst = 0.0,
    this.roundOff = 0.0,
    this.grandTotal = 0.0,
    this.reverseCharge = false,
    this.paymentTerms,
    this.transportMode,
    this.ewayBillNumber,
    this.createdAt,
  });

  // Convert Invoice Model into SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'invoice_date': invoiceDate.toIso8601String(),
      'customer_id': customerId,
      'customer_name': customerName,
      'customer_address': customerAddress,
      'customer_phone': customerPhone,
      'customer_gstin': customerGstin,
      'customer_state': customerState,
      'customer_state_code': customerStateCode,
      'place_of_supply': placeOfSupply,
      'status': status,
      'subtotal': subtotal,
      'discount_total': discountTotal,
      'taxable_total': taxableTotal,
      'cgst': cgst,
      'sgst': sgst,
      'igst': igst,
      'round_off': roundOff,
      'grand_total': grandTotal,
      'reverse_charge': reverseCharge ? 1 : 0,
      'payment_terms': paymentTerms,
      'transport_mode': transportMode,
      'eway_bill_no': ewayBillNumber,
      'created_at':
      (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  // Create Invoice Model from SQLite Map
  factory InvoiceModel.fromMap(Map<String, dynamic> map) {
    return InvoiceModel(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number'] as String? ?? '',
      invoiceDate: DateTime.parse(
        map['invoice_date'] as String,
      ),
      customerId: map['customer_id'] as int?,
      customerName: map['customer_name'] as String? ?? '',
      customerAddress: map['customer_address'] as String?,
      customerPhone: map['customer_phone'] as String?,
      customerGstin: map['customer_gstin'] as String?,
      customerState: map['customer_state'] as String?,
      customerStateCode: map['customer_state_code'] as String?,
      placeOfSupply: map['place_of_supply'] as String?,
      status: map['status'] as String? ?? 'draft',
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountTotal:
      (map['discount_total'] as num?)?.toDouble() ?? 0.0,
      taxableTotal:
      (map['taxable_total'] as num?)?.toDouble() ?? 0.0,
      cgst: (map['cgst'] as num?)?.toDouble() ?? 0.0,
      sgst: (map['sgst'] as num?)?.toDouble() ?? 0.0,
      igst: (map['igst'] as num?)?.toDouble() ?? 0.0,
      roundOff: (map['round_off'] as num?)?.toDouble() ?? 0.0,
      grandTotal:
      (map['grand_total'] as num?)?.toDouble() ?? 0.0,
      reverseCharge:
      (map['reverse_charge'] as int? ?? 0) == 1,
      paymentTerms: map['payment_terms'] as String?,
      transportMode: map['transport_mode'] as String?,
      ewayBillNumber: map['eway_bill_no'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
    );
  }

  // Invoice status checks
  bool get isDraft => status == 'draft';

  bool get isFinal => status == 'final';

  bool get isCancelled => status == 'cancelled';

  // Create updated copy
  InvoiceModel copyWith({
    int? id,
    String? invoiceNumber,
    DateTime? invoiceDate,
    int? customerId,
    String? customerName,
    String? customerAddress,
    String? customerPhone,
    String? customerGstin,
    String? customerState,
    String? customerStateCode,
    String? placeOfSupply,
    String? status,
    double? subtotal,
    double? discountTotal,
    double? taxableTotal,
    double? cgst,
    double? sgst,
    double? igst,
    double? roundOff,
    double? grandTotal,
    bool? reverseCharge,
    String? paymentTerms,
    String? transportMode,
    String? ewayBillNumber,
    DateTime? createdAt,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerAddress: customerAddress ?? this.customerAddress,
      customerPhone: customerPhone ?? this.customerPhone,
      customerGstin: customerGstin ?? this.customerGstin,
      customerState: customerState ?? this.customerState,
      customerStateCode:
      customerStateCode ?? this.customerStateCode,
      placeOfSupply: placeOfSupply ?? this.placeOfSupply,
      status: status ?? this.status,
      subtotal: subtotal ?? this.subtotal,
      discountTotal: discountTotal ?? this.discountTotal,
      taxableTotal: taxableTotal ?? this.taxableTotal,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      igst: igst ?? this.igst,
      roundOff: roundOff ?? this.roundOff,
      grandTotal: grandTotal ?? this.grandTotal,
      reverseCharge: reverseCharge ?? this.reverseCharge,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      transportMode: transportMode ?? this.transportMode,
      ewayBillNumber: ewayBillNumber ?? this.ewayBillNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
