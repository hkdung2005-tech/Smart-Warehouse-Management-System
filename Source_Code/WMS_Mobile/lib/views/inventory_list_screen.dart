import 'package:flutter/material.dart';
import '../data/services/api_service.dart';

class InventoryListScreen extends StatefulWidget {
  const InventoryListScreen({super.key});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> inventoryItems = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    setState(() => isLoading = true);
    final data = await _apiService.getInventoryFefoView();
    if (mounted) {
      setState(() {
        inventoryItems = data;
        isLoading = false;
      });
    }
  }

  // Format ngày tháng "2026-12-29T00:00:00" -> "29/12/2026"
  String _formatDate(String dateStr) {
    try {
      DateTime dt = DateTime.parse(dateStr);
      return "${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}";
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('📦 Chi Tiết Tồn Kho', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: const Color(0xFFDEFF9A),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadInventory)
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFDEFF9A)))
          : inventoryItems.isEmpty
              ? const Center(child: Text("Kho hiện đang trống.", style: TextStyle(color: Colors.white70)))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: inventoryItems.length,
                  itemBuilder: (context, index) {
                    var item = inventoryItems[index];
                    int daysToExpiry = item['daysToExpiry'] ?? 0;
                    
                    // Phân loại màu sắc theo HSD
                    Color expiryColor = Colors.greenAccent;
                    if (daysToExpiry < 30) expiryColor = Colors.redAccent;
                    else if (daysToExpiry < 90) expiryColor = Colors.orangeAccent;

                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Tên SP và Số lượng
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(item['productName'], style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(color: const Color(0xFFDEFF9A), borderRadius: BorderRadius.circular(8)),
                                  child: Text("SL: ${item['quantity']}", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
                                )
                              ],
                            ),
                            const Divider(color: Colors.white24, height: 20),
                            
                            // Kệ, Lô, HSD
                            Row(
                              children: [
                                const Icon(Icons.location_on, color: Colors.cyanAccent, size: 18),
                                const SizedBox(width: 5),
                                Text("Kệ: ${item['locationCode']}", style: const TextStyle(color: Colors.white70)),
                                const SizedBox(width: 20),
                                const Icon(Icons.qr_code_2, color: Colors.purpleAccent, size: 18),
                                const SizedBox(width: 5),
                                Text("Lô: ${item['lotNumber']}", style: const TextStyle(color: Colors.white70)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(Icons.calendar_month, color: expiryColor, size: 18),
                                const SizedBox(width: 5),
                                Text("HSD: ${_formatDate(item['expiryDate'])}", style: const TextStyle(color: Colors.white70)),
                                const Spacer(),
                                Text(
                                  daysToExpiry < 0 ? "ĐÃ HẾT HẠN" : "Còn $daysToExpiry ngày",
                                  style: TextStyle(color: expiryColor, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}