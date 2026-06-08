import 'package:flutter/material.dart';
import '../data/services/api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late TabController _tabController;

  List<dynamic> grnList = [];
  List<dynamic> ginList = [];
  List<dynamic> sccList = [];
  bool isLoading = true;

  // Biến phục vụ Tìm kiếm và Lọc
  String searchQuery = "";
  String selectedStatus = "TẤT CẢ";
  final List<String> statusOptions = ["TẤT CẢ", "PENDING", "IN_PROGRESS", "REVIEW_REQUIRED", "COMPLETED", "CANCELED", "DRAFT"];
  
  // 🔴 BIẾN LƯU KHOẢNG THỜI GIAN LỌC
  DateTime? startDate;
  DateTime? endDate;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        // Reset bộ lọc khi chuyển Tab
        setState(() {
          searchQuery = "";
          selectedStatus = "TẤT CẢ";
          startDate = null;
          endDate = null;
        });
      }
    });
    _loadAllHistory();
  }

  Future<void> _loadAllHistory() async {
    setState(() => isLoading = true);
    var grns = await _apiService.getAllGrns();
    var gins = await _apiService.getAllGins();
    var sccs = await _apiService.getAllSccs();

    if (mounted) {
      setState(() {
        grnList = grns;
        ginList = gins;
        sccList = sccs;
        isLoading = false;
      });
    }
  }

  // 🔴 HÀM MỞ LỊCH CHỌN NGÀY (DATE RANGE PICKER)
  // 🔴 HÀM MỞ LỊCH CHỌN NGÀY (ĐÃ FIX LỖI TÀNG HÌNH CHỮ)
  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: 'CHỌN KHOẢNG THỜI GIAN LỌC',
      cancelText: 'HỦY',
      confirmText: 'CHỌN',
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate!, end: endDate!)
          : null,
      builder: (context, child) {
        return Theme(
          // 🔴 Ép cứng dùng ThemeData.dark() làm gốc để không bị lọt nền trắng
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFDEFF9A), // Màu của ngày được chọn (Vàng chanh)
              onPrimary: Colors.black,    // Màu chữ nằm trên ngày được chọn
              surface: Color(0xFF2C2C2C), // Màu nền của các ô ngày
              onSurface: Colors.white,    // Màu chữ của các ngày bình thường
            ),
            scaffoldBackgroundColor: const Color(0xFF121212), // Màu nền tổng thể của toàn màn hình lịch
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1E1E1E), // Thanh tiêu đề lịch
              foregroundColor: Color(0xFFDEFF9A), // Chữ trên thanh tiêu đề
              iconTheme: IconThemeData(color: Color(0xFFDEFF9A)), // Nút back/tắt
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        startDate = picked.start;
        // Chỉnh cho đến cuối ngày của endDate để bao quát hết dữ liệu ngày hôm đó
        endDate = picked.end.add(const Duration(hours: 23, minutes: 59, seconds: 59));
      });
    }
  }

  // Hàm lọc dữ liệu nội bộ
  List<dynamic> _getFilteredList(List<dynamic> rawList, String idKey) {
    return rawList.where((item) {
      // 1. Lọc trạng thái
      bool matchStatus = selectedStatus == "TẤT CẢ" || item['status'] == selectedStatus;
      
      // 2. Lọc mã phiếu
      String code = (item[idKey] ?? item['id'].toString()).toString().toLowerCase();
      bool matchSearch = searchQuery.isEmpty || code.contains(searchQuery.toLowerCase());
      
      // 3. 🔴 LỌC THEO NGÀY GIỜ
      bool matchDate = true;
      if (startDate != null && endDate != null) {
        // Dự phòng các tên trường ngày tháng trả về từ API (C# thường dùng createdAt hoặc createdDate)
        String? dateStr = item['createdAt'] ?? item['createdDate'] ?? item['timestamp'] ?? item['expectedDate'];
        if (dateStr != null) {
          try {
            DateTime itemDate = DateTime.parse(dateStr).toLocal();
            // Nếu ngày của phiếu nằm trong khoảng start -> end thì hợp lệ
            matchDate = itemDate.isAfter(startDate!.subtract(const Duration(seconds: 1))) && 
                        itemDate.isBefore(endDate!.add(const Duration(seconds: 1)));
          } catch (e) {
            // Lỗi parse ngày thì giữ nguyên
          }
        }
      }

      return matchStatus && matchSearch && matchDate;
    }).toList();
  }

  Widget _buildTabContent(List<dynamic> rawList, String idKey, IconData icon, Color color) {
    var filteredList = _getFilteredList(rawList, idKey);

    return Column(
      children: [
        // 🔴 KHU VỰC BỘ LỌC (TÌM KIẾM + TRẠNG THÁI + NGÀY)
        Container(
          padding: const EdgeInsets.all(10),
          color: const Color(0xFF1E1E1E),
          child: Column(
            children: [
              // Hàng 1: Search & Status
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Tìm mã phiếu...',
                        hintStyle: const TextStyle(color: Colors.grey),
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFF2C2C2C),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                      onChanged: (value) => setState(() => searchQuery = value),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(color: const Color(0xFF2C2C2C), borderRadius: BorderRadius.circular(10)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          dropdownColor: const Color(0xFF2C2C2C),
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          value: selectedStatus,
                          icon: const Icon(Icons.filter_list, color: Colors.grey),
                          items: statusOptions.map((String value) {
                            return DropdownMenuItem<String>(value: value, child: Text(value));
                          }).toList(),
                          onChanged: (newValue) => setState(() => selectedStatus = newValue!),
                        ),
                      ),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 10),
              
              // Hàng 2: Lọc theo khoảng ngày
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _selectDateRange,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C2C2C),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: startDate != null ? color : Colors.transparent), // Phát sáng khi có chọn ngày
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_month, color: startDate != null ? color : Colors.grey, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              startDate == null 
                                ? "Lọc theo khoảng ngày (Từ - Đến)" 
                                : "Từ ${startDate!.day}/${startDate!.month}/${startDate!.year}  ➔  ${endDate!.day}/${endDate!.month}/${endDate!.year}",
                              style: TextStyle(
                                color: startDate != null ? Colors.white : Colors.grey, 
                                fontSize: 13,
                                fontWeight: startDate != null ? FontWeight.bold : FontWeight.normal
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Nút Xóa khoảng ngày nếu đã chọn
                  if (startDate != null) ...[
                    const SizedBox(width: 5),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.redAccent),
                      onPressed: () => setState(() { startDate = null; endDate = null; }),
                    )
                  ]
                ],
              ),
            ],
          ),
        ),
        
        // Danh sách phiếu
        Expanded(
          child: filteredList.isEmpty
              ? const Center(child: Text("Không tìm thấy kết quả phù hợp.", style: TextStyle(color: Colors.white70)))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    var item = filteredList[index];
                    String status = item['status'] ?? 'UNKNOWN';
                    
                    Color statusColor = Colors.grey;
                    if (status == 'COMPLETED') statusColor = Colors.green;
                    else if (status == 'IN_PROGRESS') statusColor = Colors.orange;
                    else if (status == 'REVIEW_REQUIRED') statusColor = Colors.redAccent;
                    else if (status == 'PENDING' || status == 'DRAFT') statusColor = Colors.cyanAccent;

                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
                        title: Text(item[idKey] ?? 'Mã phiếu', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Trạng thái: $status", style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                              // Hiển thị ngày tạo/nhập để Quản lý dễ xem (nếu có)
                              if (item['createdAt'] != null || item['createdDate'] != null)
                                Text("Ngày: ${item['createdAt'] ?? item['createdDate']}", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 16),
                      ),
                    );
                  },
                ),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('LỊCH SỬ GIAO DỊCH', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: const Color(0xFFDEFF9A),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFFDEFF9A),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFFDEFF9A),
          tabs: const [
            Tab(text: "NHẬP (GRN)"),
            Tab(text: "XUẤT (GIN)"),
            Tab(text: "KIỂM KÊ (SCC)"),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFDEFF9A)))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTabContent(grnList, 'grnNumber', Icons.download_rounded, const Color(0xFFDEFF9A)), 
                _buildTabContent(ginList, 'ginNumber', Icons.upload_rounded, Colors.orangeAccent), 
                _buildTabContent(sccList, 'sccNumber', Icons.fact_check, Colors.cyanAccent), 
              ],
            ),
    );
  }
}