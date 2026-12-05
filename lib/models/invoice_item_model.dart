
class InvoiceItemModel {
  final int? id;

  // Invoice and Product connection
  final int invoiceId;
  final int productId;

  // Product details snapshot
  final String model;
  final String? productName;
  final String? hsn;

  // Quantity and pricing
  final int quantity;
  final double basePrice;
  final double discountPercent;
  final double discountAmount;
  final double taxableAmount;

  // GST details
  final double gstRate;
  final double cgst;
  final double sgst;
  final double igst;

  // Final line amount
  final double totalAmount;

  const InvoiceItemModel({
    this.id,
    required this.invoiceId,
    required this.productId,
    required this.model,
    this.productName,
    this.hsn,
    required this.quantity,
    required this.basePrice,
    this.discountPercent = 0.0,
    this.discountAmount = 0.0,
    required this.taxableAmount,
    this.gstRate = 0.0,
    this.cgst = 0.0,
    this.sgst = 0.0,
    this.igst = 0.0,
    required this.totalAmount,
  });

  // Convert to SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'product_id': productId,
      'model_snapshot': model,
      'product_name_snapshot': productName,
      'hsn_snapshot': hsn,
      'quantity': quantity,
      'base_price': basePrice,
      'discount_percent': discountPercent,
      'discount_amount': discountAmount,
      'taxable_amount': taxableAmount,
      'gst_rate': gstRate,
      'cgst': cgst,
      'sgst': sgst,
      'igst': igst,
      'total_amount': totalAmount,
    };
  }

  // Create from SQLite Map
  factory InvoiceItemModel.fromMap(
      Map<String, dynamic> map,
      ) {
    return InvoiceItemModel(
      id: map['id'] as int?,
      invoiceId: map['invoice_id'] as int,
      productId: map['product_id'] as int,
      model: map['model_snapshot'] as String? ?? '',
      productName: map['product_name_snapshot'] as String?,
      hsn: map['hsn_snapshot'] as String?,
      quantity: map['quantity'] as int? ?? 0,
      basePrice:
      (map['base_price'] as num?)?.toDouble() ?? 0.0,
      discountPercent:
      (map['discount_percent'] as num?)?.toDouble() ?? 0.0,
      discountAmount:
      (map['discount_amount'] as num?)?.toDouble() ?? 0.0,
      taxableAmount:
      (map['taxable_amount'] as num?)?.toDouble() ?? 0.0,
      gstRate:
      (map['gst_rate'] as num?)?.toDouble() ?? 0.0,
      cgst: (map['cgst'] as num?)?.toDouble() ?? 0.0,
      sgst: (map['sgst'] as num?)?.toDouble() ?? 0.0,
      igst: (map['igst'] as num?)?.toDouble() ?? 0.0,
      totalAmount:
      (map['total_amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  // Total discount for this product line
  double get totalDiscount => discountAmount;

  // Create updated copy
  InvoiceItemModel copyWith({
    int? id,
    int? invoiceId,
    int? productId,
    String? model,
    String? productName,
    String? hsn,
    int? quantity,
    double? basePrice,
    double? discountPercent,
    double? discountAmount,
    double? taxableAmount,
    double? gstRate,
    double? cgst,
    double? sgst,
    double? igst,
    double? totalAmount,
  }) {
    return InvoiceItemModel(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      productId: productId ?? this.productId,
      model: model ?? this.model,
      productName: productName ?? this.productName,
      hsn: hsn ?? this.hsn,
      quantity: quantity ?? this.quantity,
      basePrice: basePrice ?? this.basePrice,
      discountPercent:
      discountPercent ?? this.discountPercent,
      discountAmount: discountAmount ?? this.discountAmount,
      taxableAmount: taxableAmount ?? this.taxableAmount,
      gstRate: gstRate ?? this.gstRate,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      igst: igst ?? this.igst,
      totalAmount: totalAmount ?? this.totalAmount,
    );
  }
}
