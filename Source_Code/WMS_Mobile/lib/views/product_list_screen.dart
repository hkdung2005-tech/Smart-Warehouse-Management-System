import 'package:flutter/material.dart';
import '../data/services/api_service.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> products = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => isLoading = true);
    final data = await _apiService.getAllProducts();
    if (mounted) {
      setState(() {
        products = data;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('🔺 Danh Mục Sản Phẩm', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: Colors.purpleAccent, // Tone màu tím giống thẻ Danh mục SP
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadProducts)
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.purpleAccent))
          : products.isEmpty
              ? const Center(child: Text("Chưa có sản phẩm nào trong hệ thống.", style: TextStyle(color: Colors.white70)))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    var item = products[index];
                    bool isActive = item['isActive'] ?? true;

                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(15),
                        leading: CircleAvatar(
                          backgroundColor: isActive ? Colors.purpleAccent.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
                          child: Icon(Icons.category, color: isActive ? Colors.purpleAccent : Colors.grey),
                        ),
                        title: Text(item['productName'], style: TextStyle(color: isActive ? Colors.white : Colors.grey, fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Mã Barcode: ${item['barcode'] ?? 'N/A'}", style: const TextStyle(color: Colors.white70)),
                              Text("Đơn vị tính: ${item['unitOfMeasure'] ?? 'N/A'}", style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(5)
                          ),
                          child: Text(
                            isActive ? "Đang GD" : "Ngừng GD",
                            style: TextStyle(color: isActive ? Colors.greenAccent : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}