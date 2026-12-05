
class ProductModel {
  final int? id;
  final String model;
  final String hsn;
  final double price;
  final double gstRate;
  final bool isActive;

  ProductModel({
    this.id,
    required this.model,
    required this.hsn,
    required this.price,
    required this.gstRate,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'model': model,
      'hsn': hsn,
      'default_price': price,
      'gst_rate': gstRate,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      model: map['model'] as String,
      hsn: map['hsn'] as String? ?? '',
      price: (map['default_price'] as num).toDouble(),
      gstRate: (map['gst_rate'] as num).toDouble(),
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }
}
