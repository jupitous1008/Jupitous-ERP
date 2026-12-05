
class StockItemModel {
  final int? id;

  // Product identification
  final int productId;
  final String productName;
  final String category;
  final String model;

  // Scanned information
  final String serialNumber;
  final String? barcode;

  // Stock information
  final String status;
  final int? invoiceId;

  // Date information
  final DateTime? createdAt;
  final DateTime? dispatchedAt;

  StockItemModel({
    this.id,
    required this.productId,
    required this.productName,
    required this.category,
    required this.model,
    required this.serialNumber,
    this.barcode,
    this.status = 'available',
    this.invoiceId,
    this.createdAt,
    this.dispatchedAt,
  });

  // Convert object into SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'serial_number': serialNumber,
      'barcode': barcode,
      'status': status,
      'dispatched_invoice_id': invoiceId,
      'created_at':
      (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  // Create object from SQLite Map
  factory StockItemModel.fromMap(
      Map<String, dynamic> map,
      ) {
    return StockItemModel(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String? ?? '',
      category: map['category'] as String? ?? 'Other',
      model: map['model'] as String? ?? '',
      serialNumber: map['serial_number'] as String,
      barcode: map['barcode'] as String?,
      status: map['status'] as String? ?? 'available',
      invoiceId: map['dispatched_invoice_id'] as int?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
      dispatchedAt: map['dispatched_at'] != null
          ? DateTime.parse(map['dispatched_at'] as String)
          : null,
    );
  }

  // Check whether item is available in stock
  bool get isAvailable => status == 'available';

  // Check whether item is dispatched
  bool get isDispatched => status == 'dispatched';

  // Create updated copy
  StockItemModel copyWith({
    int? id,
    int? productId,
    String? productName,
    String? category,
    String? model,
    String? serialNumber,
    String? barcode,
    String? status,
    int? invoiceId,
    DateTime? createdAt,
    DateTime? dispatchedAt,
  }) {
    return StockItemModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      category: category ?? this.category,
      model: model ?? this.model,
      serialNumber: serialNumber ?? this.serialNumber,
      barcode: barcode ?? this.barcode,
      status: status ?? this.status,
      invoiceId: invoiceId ?? this.invoiceId,
      createdAt: createdAt ?? this.createdAt,
      dispatchedAt: dispatchedAt ?? this.dispatchedAt,
    );
  }
}
