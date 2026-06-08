class PickingItem {
  final int ginItemId;
  final int productId;
  final String productName;
  final String locationCode;
  final String lotNumber;
  final int requestedQty;
  final int pickedQty;
  final String status;

  PickingItem({
    required this.ginItemId,
    required this.productId,
    required this.productName,
    required this.locationCode,
    required this.lotNumber,
    required this.requestedQty,
    required this.pickedQty,
    required this.status,
  });

  factory PickingItem.fromJson(Map<String, dynamic> json) {
    return PickingItem(
      ginItemId: json['ginItemId'] ?? 0,
      productId: json['productId'] ?? 0,
      productName: json['productName'] ?? '',
      locationCode: json['locationCode'] ?? '',
      lotNumber: json['lotNumber'] ?? '',
      requestedQty: json['requestedQty'] ?? 0,
      pickedQty: json['pickedQty'] ?? 0,
      status: json['status'] ?? 'PENDING',
    );
  }
}