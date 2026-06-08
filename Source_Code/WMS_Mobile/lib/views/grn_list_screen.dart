import 'package:flutter/material.dart';
import '../data/services/api_service.dart';
import 'scanner_screen.dart';

class GrnListScreen extends StatefulWidget {
  final String staffName;
  final int staffId; // 1. Tiếp nhận ID nhân viên từ LoginScreen gửi qua

  const GrnListScreen({
    super.key, 
    required this.staffName, 
    required this.staffId, // 2. Bắt buộc truyền tham số staffId
  });

  @override
  State<GrnListScreen> createState() => _GrnListScreenState();
}

class _GrnListScreenState extends State<GrnListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _grnList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchGrns();
  }

  Future<void> _fetchGrns() async {
    setState(() => _isLoading = true);
    
    // 3. Truyền widget.staffId vào hàm gọi API lấy danh sách phiếu
    final data = await _apiService.getPendingGrns(widget.staffId); 
    
    setState(() {
      _grnList = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Xin chào, ${widget.staffName}'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchGrns, // Nút tải lại danh sách
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _grnList.isEmpty
              ? const Center(child: Text('🎉 Tuyệt vời! Bạn đã hoàn thành hết việc hôm nay.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _grnList.length,
                  itemBuilder: (context, index) {
                    final grn = _grnList[index];
                    return Card(
                      elevation: 4,
                      shadowColor: Colors.blueAccent.withOpacity(0.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      margin: const EdgeInsets.only(bottom: 16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () async {
                          // ĐÃ SỬA LỖI Ở ĐÂY: Truyền grnId và staffId sang ScannerScreen
                          // Sử dụng await để chờ kết quả trả về từ màn hình quét (true/false)
                          final shouldRefresh = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ScannerScreen(
                                grnId: grn['grnId'], 
                                staffId: widget.staffId,
                              )
                            ),
                          );

                          // Nếu bên màn hình quét báo thành công (trả về true), tự động tải lại danh sách
                          if (shouldRefresh == true) {
                            _fetchGrns();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              // Icon bên trái
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue[50],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.assignment, color: Colors.blueAccent, size: 30),
                              ),
                              const SizedBox(width: 16),
                              
                              // Thông tin ở giữa
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Hiển thị mã GRN hoặc ID nếu mã rỗng
                                    Text(
                                      (grn['grnCode'] != null && grn['grnCode'].toString().isNotEmpty) 
                                          ? 'Mã: ${grn['grnCode']}' 
                                          : 'Phiếu Nhập số #${grn['grnId']}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                    ),
                                    const SizedBox(height: 6),
                                    
                                    // Hiển thị ngày tạo (cắt bớt đuôi giờ cho đẹp)
                                    Row(
                                      children: [
                                        const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          grn['createdDate'] != null 
                                              ? grn['createdDate'].toString().substring(0, 10) 
                                              : 'Hôm nay',
                                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    
                                    // Trạng thái
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: grn['status'] == 'APPROVED' ? Colors.green[50] : Colors.orange[50],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        grn['status'] == 'APPROVED' ? 'ĐÃ DUYỆT' : 'ĐANG XỬ LÝ',
                                        style: TextStyle(
                                          color: grn['status'] == 'APPROVED' ? Colors.green[700] : Colors.orange[700],
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              
                              // Mũi tên bên phải
                              const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 20),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}