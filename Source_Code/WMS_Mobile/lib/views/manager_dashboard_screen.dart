import 'package:flutter/material.dart';
import '../data/services/api_service.dart';
import 'inventory_list_screen.dart';
import 'product_list_screen.dart';
import 'history_screen.dart'; // 🔴 ĐÃ THÊM IMPORT FILE LỊCH SỬ

class ManagerDashboardScreen extends StatefulWidget {
  const ManagerDashboardScreen({super.key});

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? dashboardData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => isLoading = true);
    final data = await _apiService.getManagerDashboard();
    if (mounted) {
      setState(() {
        dashboardData = data;
        isLoading = false;
      });
    }
  }

  // Widget thẻ thống kê vuông có thể tương tác (onTap)
  Widget _buildStatCard(String title, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap, // Khi bấm vào sẽ chạy hàm này
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF2C2C2C),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withOpacity(0.5), width: 1),
            boxShadow: [BoxShadow(color: color.withOpacity(0.2), blurRadius: 8, spreadRadius: 1)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFDEFF9A)));
    }

    if (dashboardData == null) {
      return const Center(child: Text("Lỗi tải dữ liệu", style: TextStyle(color: Colors.red)));
    }

    int totalStock = dashboardData!['totalStock'] ?? 0;
    int totalProducts = dashboardData!['totalProducts'] ?? 0;
    int pendingGrns = dashboardData!['pendingGrns'] ?? 0;
    int pendingGins = dashboardData!['pendingGins'] ?? 0;
    int activeSccs = dashboardData!['activeSccs'] ?? 0;
    List<dynamic> lowStockItems = dashboardData!['lowStockItems'] ?? [];

    return RefreshIndicator(
      color: const Color(0xFFDEFF9A),
      backgroundColor: const Color(0xFF2C2C2C),
      onRefresh: _loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. TỔNG QUAN KHO
          const Text("TỔNG QUAN TỒN KHO", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const InventoryListScreen()),
              );
            },
            borderRadius: BorderRadius.circular(15), 
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFDEFF9A), Color(0xFFA5D6A7)]),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Tổng sản phẩm hiện có", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                      Text("$totalStock", style: const TextStyle(color: Colors.black, fontSize: 36, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      const Text("Bấm để xem chi tiết ➔", style: TextStyle(color: Colors.black54, fontSize: 12, fontStyle: FontStyle.italic)), 
                    ],
                  ),
                  const Icon(Icons.inventory, size: 50, color: Colors.black54),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 2. CÁC PHIẾU ĐANG TREO (CHỜ XỬ LÝ)
          const Text("CÔNG VIỆC CHỜ XỬ LÝ", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStatCard("Nhập Kho (GRN)", "$pendingGrns", Icons.download_rounded, const Color(0xFFDEFF9A)),
              const SizedBox(width: 10),
              _buildStatCard("Xuất Kho (GIN)", "$pendingGins", Icons.upload_rounded, Colors.orangeAccent),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStatCard("Kiểm Kê (SCC)", "$activeSccs", Icons.fact_check, Colors.cyanAccent),
              const SizedBox(width: 10),
              
              _buildStatCard("Danh mục SP", "$totalProducts", Icons.category, Colors.purpleAccent, onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ProductListScreen()));
              }),
            ],
          ),
          
          const SizedBox(height: 20),
          // 🔴 NÚT XEM LỊCH SỬ GIAO DỊCH (ĐÃ THÊM THEO YÊU CẦU)
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3C3C3C),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                side: const BorderSide(color: Colors.grey, width: 0.5)
              ),
              icon: const Icon(Icons.history, color: Colors.white),
              label: const Text('XEM LỊCH SỬ GIAO DỊCH (TÌM KIẾM PHIẾU)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
              },
            ),
          ),
          const SizedBox(height: 30),

          // 3. CẢNH BÁO HÀNG SẮP HẾT
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              const SizedBox(width: 10),
              const Text("CẢNH BÁO: HÀNG SẮP HẾT", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          if (lowStockItems.isEmpty)
            const Text("Mọi sản phẩm đều còn đủ tồn kho an toàn! ✅", style: TextStyle(color: Colors.green))
          else
            ...lowStockItems.map((item) {
              return Card(
                color: const Color(0xFF3C3C3C),
                child: ListTile(
                  leading: const Icon(Icons.inventory_2, color: Colors.redAccent),
                  title: Text(item['productName'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  trailing: Text("Còn: ${item['totalQuantity']}", style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              );
            }).toList(),
        ],
      ),
    );
  }
}