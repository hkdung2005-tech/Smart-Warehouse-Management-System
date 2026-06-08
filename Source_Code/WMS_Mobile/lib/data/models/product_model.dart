class ProductModel {
  final int productId;
  final String skuCode;
  final String productName;
  final String barcode;
  final int minShelfLifeDays; // 👈 ĐÃ THÊM: Số ngày lưu kho tối thiểu

  ProductModel({
    required this.productId,
    required this.skuCode,
    required this.productName,
    required this.barcode,
    required this.minShelfLifeDays, // 👈 ĐÃ THÊM
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      productId: json['productId'] ?? 0,
      skuCode: json['skuCode'] ?? '',
      productName: json['productName'] ?? '',
      barcode: json['barcode'] ?? '',
      minShelfLifeDays: json['minShelfLifeDays'] ?? 0, // 👈 ĐÃ THÊM: Tránh lỗi null, mặc định là 0
    );
  }
}