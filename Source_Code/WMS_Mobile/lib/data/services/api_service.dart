import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/location_model.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../models/picking_item_model.dart';

class ApiService {
  // Thay đổi IP này tùy theo bạn xài máy ảo (10.0.2.2) hay điện thoại thật (192.168.x.x)
  static const String baseUrl = 'http://10.0.2.2:5240/api';

  // Hàm tìm kệ hàng dựa vào mã vạch vừa quét
  Future<LocationModel?> getLocationByBarcode(String scannedBarcode) async {
    try {
      // Gọi API lấy danh sách Location
      final response = await http.get(Uri.parse('$baseUrl/Locations'));

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        
        // Tìm trong danh sách xem có kệ nào khớp với mã vạch không
        for (var item in data) {
          if (item['barcode'] == scannedBarcode) {
            return LocationModel.fromJson(item);
          }
        }
        return null; // Không tìm thấy kệ
      } else {
        throw Exception('Lỗi Server: ${response.statusCode}');
      }
    } catch (e) {
      print('Lỗi kết nối API: $e');
      return null;
    }
  }

  Future<ProductModel?> getProductByBarcode(String scannedBarcode) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Products'));

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        
        for (var item in data) {
          if (item['barcode'] == scannedBarcode) {
            return ProductModel.fromJson(item);
          }
        }
        return null; // Không tìm thấy sản phẩm
      } else {
        throw Exception('Lỗi Server: ${response.statusCode}');
      }
    } catch (e) {
      print('Lỗi kết nối API: $e');
      return null;
    }
  }

  // THAY THẾ HÀM CŨ BẰNG HÀM MỚI NÀY VÀO TRONG CLASS ApiService
  // Cập nhật hàm gọi API gửi full data lên Server (5 tham số)
  // Đổi Future<bool> thành Future<String>
  // ==========================================
  // NHÂN VIÊN: XÁC NHẬN CẤT HÀNG LÊN KỆ (Thêm Reason)
  // ==========================================
  Future<String> confirmPutAway(int grnId, int staffId, String locationCode, String lotNumber, String expiryDate, int productId, int actualQty, String reason) async {
    try {
      // 🔴 ĐÃ THÊM: Biến reason được mã hóa (encodeComponent) để gửi tiếng Việt có dấu lên C# không bị lỗi font
      String encodedReason = Uri.encodeComponent(reason);
      final response = await http.post(
        Uri.parse('$baseUrl/Grns/$grnId/ConfirmPutAway?staffId=$staffId&locationCode=$locationCode&lotNumber=$lotNumber&expiryDate=$expiryDate&productId=$productId&actualQty=$actualQty&reason=$encodedReason'),
      );
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi Server: $e";
    }
  }

  Future<UserModel?> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Auth/Login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"username": username, "password": password}),
      );

      if (response.statusCode == 200) {
        return UserModel.fromJson(jsonDecode(response.body));
      } else {
        // Ném ngoại lệ lỗi nghiệp vụ để Controller xử lý
        throw Exception(jsonDecode(response.body)['message'] ?? 'Đăng nhập thất bại');
      }
    } catch (e) {
      rethrow; // Đẩy lỗi ra ngoài cho UI hiển thị
    }
  }

  // Lấy danh sách Phiếu nhập kho (GRN)
  // Sửa hàm lấy danh sách GRN theo ID nhân viên
  Future<List<dynamic>> getPendingGrns(int staffId) async {
    try {
      // Gọi đúng URL endpoint mới thiết lập ở backend
      final response = await http.get(Uri.parse('$baseUrl/Grns/Staff/$staffId'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print('Lỗi lấy danh sách GRN: $e');
      return [];
    }
  }

  // Hàm lấy chi tiết phiếu nhập (để biết cần quét gì)
  Future<Map<String, dynamic>?> getGrnDetails(int grnId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Grns/$grnId/Details'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi lấy chi tiết phiếu: $e');
    }
    return null;
  }

  // Lấy danh sách nhiệm vụ Xuất kho (FEFO) đang chờ
  Future<List<dynamic>> getPendingGins() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Gins/PendingTasks'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi lấy danh sách GIN: $e');
    }
    return [];
  }

  // ==========================================
  // 🔴 CÁC HÀM MỚI CHO LUỒNG XUẤT KHO FEFO (GIN)
  // ==========================================
  
  // 1. Lấy danh sách Picking List (Chỉ đường đi nhặt hàng)
  Future<List<PickingItem>> getPickingList(int ginId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Gins/$ginId/PickingList'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List items = data['items'];
        return items.map((item) => PickingItem.fromJson(item)).toList();
      }
    } catch (e) {
      print('Lỗi API Xuất kho: $e');
    }
    return []; // Trả về mảng rỗng nếu lỗi
  }

  // =======================================================
  // XÁC NHẬN NHẶT HÀNG (Đã nâng cấp thêm staffId)
  // =======================================================
  Future<String> confirmPick(int ginId, int staffId, int ginItemId, String locationCode, int pickedQty, {String reason = ""}) async {
    try {
      // Nối chuỗi URL, gửi kèm staffId để Backend ghi sổ Audit Log
      String urlString = '$baseUrl/Gins/$ginId/ConfirmPick?staffId=$staffId&ginItemId=$ginItemId&locationCode=$locationCode&pickedQty=$pickedQty';
      
      // Nếu có lý do thiếu hàng thì nối thêm vào URL
      if (reason.isNotEmpty) {
        urlString += '&reason=$reason';
      }

      final response = await http.post(Uri.parse(urlString));

      if (response.statusCode == 200) {
        return "OK";
      } else {
        // Trả về thẳng câu chửi của C# (Ví dụ: "❌ LỖI HỆ THỐNG: Kệ không còn đủ hàng...")
        return response.body; 
      }
    } catch (e) {
      return "Lỗi kết nối Server: $e";
    }
  }

  // ==========================================
  // 🟢 CÁC HÀM CHO KIỂM KÊ KHO (SCC - BLIND COUNT)
  // ==========================================
  
  // 1. Lấy danh sách đếm mù (Không có số lượng dự kiến)
  Future<List<dynamic>> getBlindCountList(int sccId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Scc/$sccId/BlindCountList'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API Kiểm kê: $e');
    }
    return [];
  }

  // 2. Gửi kết quả đếm thực tế lên server
  // =======================================================
  // XÁC NHẬN SỐ LƯỢNG ĐẾM ĐƯỢC (KIỂM KÊ)
  // =======================================================
  Future<String> submitCount(int sccItemId, int actualQty, int staffId) async {
    try {
      // 🔴 Nối URL cho khớp với Backend C#
      final url = '$baseUrl/Scc/SubmitCount?sccItemId=$sccItemId&actualQty=$actualQty&staffId=$staffId';
      
      final response = await http.post(Uri.parse(url));

      if (response.statusCode == 200) {
        return "OK";
      } else {
        return response.body; 
      }
    } catch (e) {
      return "Lỗi kết nối Server: $e";
    }
  }

  // 3. Lấy danh sách phiếu kiểm kê đang IN_PROGRESS
  Future<List<dynamic>> getActiveSccs() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Scc/Active'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API lấy danh sách SCC: $e');
    }
    return [];
  }

  // ==========================================
  // 🔴 API DÀNH CHO ROLE MANAGER (QUẢN LÝ)
  // ==========================================
  
  // 1. Lấy toàn bộ danh sách Phiếu Xuất (để Manager duyệt/chốt)
  Future<List<dynamic>> getAllGins() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Gins'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API lấy toàn bộ GIN: $e');
    }
    return [];
  }

  // 2. Quản lý Chốt sổ Phiếu (Ăn điểm Update CRUD)
  Future<String> completeGin(int ginId, int managerId) async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/Gins/$ginId/Complete?managerId=$managerId'));
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi kết nối Server: $e";
    }
  }

  // 3. Quản lý Hủy Phiếu và Hoàn kho (Ăn điểm Delete/Cancel CRUD)
  Future<String> cancelGin(int ginId, int managerId) async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/Gins/$ginId/Cancel?managerId=$managerId'));
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi kết nối Server: $e";
    }
  }

  // ==========================================
  // 🟢 API DÀNH CHO MANAGER - PHIẾU NHẬP (GRN)
  // ==========================================
  
  // 1. Lấy danh sách Phiếu Nhập (GRN) đang chờ xử lý
  Future<List<dynamic>> getAllGrns() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Grns'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API lấy toàn bộ GRN: $e');
    }
    return [];
  }

  // 2. Ép chốt sổ Phiếu Nhập (GRN)
  Future<String> closeGrn(int grnId, int managerId) async {
    try {
      final response = await http.put(Uri.parse('$baseUrl/Grns/CloseGrn/$grnId?managerId=$managerId'));
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi kết nối Server: $e";
    }
  }

  // 3. Hủy / Từ chối Phiếu Nhập (GRN)
  Future<String> rejectGrn(int grnId, int managerId, String reason) async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/Grns/$grnId/Reject?managerId=$managerId&reason=$reason'));
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi kết nối Server: $e";
    }
  }

 // Hàm Tạo Phiếu Nhập Mới (Ăn điểm Create CRUD)
  Future<String> createGrn(int managerId, String reason, int productId, int quantity) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Grns/Create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "notes": reason, // 🔴 Nối biến reason của form vào cột notes của Database
          "createdById": managerId,
          "grnDetails": [
            {
              "productId": productId, 
              "expectedQuantity": quantity
            }
          ]
        }),
      );
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi Server: $e";
    }
  }

  // Hàm Duyệt Phiếu GRN (Áp dụng 4-eyes)
  Future<String> approveGrn(int grnId, int approvedById, int assignedStaffId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Grns/$grnId/Approve?approvedById=$approvedById&assignedStaffId=$assignedStaffId'),
      );
      if (response.statusCode == 200) return "OK";
      
      // 🔴 SỬA LỖI Ở ĐÂY: Trả thẳng câu chửi của C# về luôn, không dùng jsonDecode nữa
      return response.body; 
    } catch (e) {
      return "Lỗi Server: $e";
    }
  }

  // ==========================================
  // 🟢 API SẢN PHẨM (PRODUCTS)
  // ==========================================
  Future<List<dynamic>> getAllProducts() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Products'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API lấy danh sách sản phẩm: $e');
    }
    return [];
  }

  // ==========================================
  // 🟢 API LẤY DANH SÁCH NHÂN VIÊN (STAFF)
  // ==========================================
  Future<List<dynamic>> getAllStaffs() async {
    try {
      // 🔴 Đã sửa đường dẫn khớp với UsersController của bạn
      final response = await http.get(Uri.parse('$baseUrl/Users')); 
      if (response.statusCode == 200) {
        List<dynamic> allUsers = jsonDecode(response.body);
        // Chỉ lọc ra những người là Staff
        return allUsers.where((user) => user['role'] == 'Staff').toList();
      }
    } catch (e) {
      print('Lỗi API lấy danh sách User: $e');
    }
    return [];
  }

  // Hàm Tạo Phiếu Xuất Mới (Ăn điểm Create CRUD)
  // Hàm Tạo Phiếu Xuất Mới (Ăn điểm Create CRUD)
  Future<String> createGin(int managerId, String reason, int productId, int quantity) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Gins/Create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "reason": reason,
          "createdBy": managerId, // 🔴 Đã sửa thành createdBy
          "items": [              // 🔴 Đã sửa thành items
            {
              "productId": productId, 
              "quantity": quantity  // 🔴 Đã sửa thành quantity
            }
          ]
        }),
      );
      
      if (response.statusCode == 200) return "OK";
      
      // Bắt lỗi C# trả về để hiện lên màn hình
      return response.body; 
    } catch (e) {
      return "Lỗi Server: $e";
    }
  }

  // Hàm Duyệt Phiếu Xuất (Kích hoạt FEFO tự động)
  Future<String> approveGin(int ginId, int managerId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Gins/$ginId/ApproveWithFEFO?approvedBy=$managerId'),
      );
      if (response.statusCode == 200) return "OK";
      return response.body; 
    } catch (e) {
      return "Lỗi Server: $e";
    }
  }

  // ==========================================
  // 🟢 API KIỂM KÊ (SCC)
  // ==========================================
  Future<List<dynamic>> getAllSccs() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Scc'));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) { print('Lỗi SCC: $e'); }
    return [];
  }

  Future<String> createScc(int managerId) async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/Scc/Create?createdBy=$managerId'));
      if (response.statusCode == 200) return "OK";
      return response.body;
    } catch (e) { return "Lỗi Server: $e"; }
  }

  // 🔴 ĐÃ NÂNG CẤP: Hỗ trợ kiểm kê theo Kệ, Sản phẩm hoặc Toàn kho
  Future<String> startScc(int sccId, int managerId, {String? locationCode, int? productId}) async {
    try {
      String url = '$baseUrl/Scc/$sccId/Start?managerId=$managerId';
      
      // Nếu có truyền mã Kệ thì nối vào URL
      if (locationCode != null && locationCode.isNotEmpty) {
        url += '&locationCode=$locationCode';
      }
      // Nếu có truyền ID Sản phẩm thì nối vào URL
      if (productId != null) {
        url += '&productId=$productId';
      }

      final response = await http.post(Uri.parse(url));
      if (response.statusCode == 200) return "OK";
      return response.body;
    } catch (e) { 
      return "Lỗi Server: $e"; 
    }
  }

  Future<List<dynamic>> reviewScc(int sccId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Scc/$sccId/Review'));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) { print('Lỗi Review SCC: $e'); }
    return [];
  }

  Future<String> completeScc(int sccId, int managerId, String auditNote) async {
    try {
      String encodedNote = Uri.encodeComponent(auditNote); // Encode tiếng Việt
      final response = await http.post(Uri.parse('$baseUrl/Scc/$sccId/Complete?managerId=$managerId&auditNote=$encodedNote'));
      if (response.statusCode == 200) return "OK";
      return response.body;
    } catch (e) { return "Lỗi Server: $e"; }
  }

  // Nhân viên nộp kết quả đếm cho Quản lý
  Future<String> submitSccToManager(int sccId, int staffId) async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/Scc/$sccId/SubmitToManager?staffId=$staffId'));
      if (response.statusCode == 200) return "OK";
      return response.body;
    } catch (e) { return "Lỗi Server: $e"; }
  }

  // Quản lý từ chối và bắt đếm lại
  Future<String> requestRecountScc(int sccId, int managerId, String reason) async {
    try {
      String encodedReason = Uri.encodeComponent(reason);
      final response = await http.post(Uri.parse('$baseUrl/Scc/$sccId/RequestRecount?managerId=$managerId&reason=$encodedReason'));
      if (response.statusCode == 200) return "OK";
      return response.body;
    } catch (e) { return "Lỗi Server: $e"; }
  }

  // ==========================================
  // 🔔 API THÔNG BÁO (NOTIFICATIONS)
  // ==========================================
  Future<List<dynamic>> getManagerNotifications() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Notifications/Manager'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API Thông báo: $e');
    }
    return [];
  }

  // ==========================================
  // 📊 API DASHBOARD THỐNG KÊ
  // ==========================================
  Future<Map<String, dynamic>?> getManagerDashboard() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Dashboard/Manager'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API Dashboard: $e');
    }
    return null;
  }

  // ==========================================
  // 📦 API CHI TIẾT TỒN KHO (FEFO VIEW)
  // ==========================================
  Future<List<dynamic>> getInventoryFefoView() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/Inventory/FEFO-View'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Lỗi API Chi tiết tồn kho: $e');
    }
    return [];
  }
}