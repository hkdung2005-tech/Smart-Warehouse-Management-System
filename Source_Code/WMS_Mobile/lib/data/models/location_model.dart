class LocationModel {
  final int locationId;
  final String locationCode;
  final String barcode;
  final String zone;
  final String aisle;

  LocationModel({
    required this.locationId,
    required this.locationCode,
    required this.barcode,
    required this.zone,
    required this.aisle,
  });

  // Hàm này giúp chuyển đổi JSON từ API thành Object trong Dart
  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      locationId: json['locationId'] ?? 0,
      locationCode: json['locationCode'] ?? '',
      barcode: json['barcode'] ?? '',
      zone: json['zone'] ?? '',
      aisle: json['aisle'] ?? '',
    );
  }
}