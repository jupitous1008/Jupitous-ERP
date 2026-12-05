
class InvoiceSerialModel {
  final int? id;

  // Invoice connection
  final int invoiceId;

  // Invoice item connection
  final int invoiceItemId;

  // Stock item connection
  final int stockItemId;

  // Product serial number
  final String serialNumber;

  // Product model snapshot
  final String? model;

  // Date
  final DateTime? createdAt;

  const InvoiceSerialModel({
    this.id,
    required this.invoiceId,
    required this.invoiceItemId,
    required this.stockItemId,
    required this.serialNumber,
    this.model,
    this.createdAt,
  });

  // Convert object into SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'invoice_item_id': invoiceItemId,
      'stock_item_id': stockItemId,
      'serial_number': serialNumber,
      'model_snapshot': model,
      'created_at':
      (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  // Create object from SQLite Map
  factory InvoiceSerialModel.fromMap(
      Map<String, dynamic> map,
      ) {
    return InvoiceSerialModel(
      id: map['id'] as int?,
      invoiceId: map['invoice_id'] as int,
      invoiceItemId: map['invoice_item_id'] as int,
      stockItemId: map['stock_item_id'] as int,
      serialNumber: map['serial_number'] as String,
      model: map['model_snapshot'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
    );
  }

  // Create updated copy
  InvoiceSerialModel copyWith({
    int? id,
    int? invoiceId,
    int? invoiceItemId,
    int? stockItemId,
    String? serialNumber,
    String? model,
    DateTime? createdAt,
  }) {
    return InvoiceSerialModel(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      invoiceItemId: invoiceItemId ?? this.invoiceItemId,
      stockItemId: stockItemId ?? this.stockItemId,
      serialNumber: serialNumber ?? this.serialNumber,
      model: model ?? this.model,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
