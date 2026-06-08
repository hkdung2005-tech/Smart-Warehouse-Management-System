import '../data/services/api_service.dart';
import '../data/models/location_model.dart';
import '../data/models/product_model.dart';

class ScannerController {
  final ApiService _apiService = ApiService();

  Future<String> processScannedBarcode(String barcode, {List<int>? validProductIds}) async {
    // 1. Nếu mã có chữ "LOC-", hệ thống hiểu đây là Kệ hàng
    if (barcode.startsWith('LOC-')) {
      LocationModel? location = await _apiService.getLocationByBarcode(barcode);
      
      if (location != null) {
        return "✅ Tìm thấy Kệ: ${location.locationCode}\nKhu: ${location.zone} - ${location.aisle}";
      } else {
        return "❌ Kệ hàng không tồn tại!";
      }
    } 
    // 2. Các trường hợp còn lại, hệ thống sẽ dò tìm Sản phẩm
    else {
      ProductModel? product = await _apiService.getProductByBarcode(barcode);
      
      if (product != null) {
        // 🔴 BỨC TƯỜNG LỬA FLUTTER
        if (validProductIds != null && !validProductIds.contains(product.productId)) {
          return "❌ LỖI: Sản phẩm '${product.productName}' không có trong danh sách cần cất của phiếu này!";
        }
        return "📦 Sản phẩm: ${product.productName}\nSKU: ${product.skuCode}";
      } else {
        return "⚠️ Mã quét được: $barcode\n(Không tìm thấy dữ liệu trong hệ thống)";
      }
    }
  }
}