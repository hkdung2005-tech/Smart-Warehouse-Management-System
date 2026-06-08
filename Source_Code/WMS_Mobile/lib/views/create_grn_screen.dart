import 'package:flutter/material.dart';
import '../data/services/api_service.dart';

class CreateGrnScreen extends StatefulWidget {
  final int managerId;
  const CreateGrnScreen({Key? key, required this.managerId}) : super(key: key);

  @override
  State<CreateGrnScreen> createState() => _CreateGrnScreenState();
}

class _CreateGrnScreenState extends State<CreateGrnScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController();
  
  int? _selectedProductId; 
  bool _isLoading = false;
  bool _isLoadingProducts = true; // Biến xoay vòng tròn lúc đang load API sản phẩm
  List<dynamic> _products = []; // Danh sách sản phẩm từ API

  @override
  void initState() {
    super.initState();
    _loadProductsFromApi(); // Gọi API ngay khi mở màn hình
  }

  // 🔴 HÀM BỐC DỮ LIỆU SẢN PHẨM TỪ C#
  Future<void> _loadProductsFromApi() async {
    var products = await _apiService.getAllProducts();
    setState(() {
      _products = products;
      if (_products.isNotEmpty) {
        // Mặc định chọn sản phẩm đầu tiên trong danh sách lấy về
        _selectedProductId = _products[0]['productId']; 
      }
      _isLoadingProducts = false;
    });
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return; 
    if (_selectedProductId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn sản phẩm!'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    String result = await _apiService.createGrn(
      widget.managerId, 
      _reasonController.text.trim(), 
      _selectedProductId!, 
      int.parse(_qtyController.text.trim())
    );

    setState(() => _isLoading = false);

    if (result == "OK") {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🎉 Tạo phiếu nháp thành công!'), backgroundColor: Colors.green));
      Navigator.pop(context); // Đóng form quay về màn hình trước
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('TẠO PHIẾU NHẬP KHO', style: TextStyle(color: Color(0xFFDEFF9A))),
        backgroundColor: const Color(0xFF1E1E1E),
        iconTheme: const IconThemeData(color: Color(0xFFDEFF9A)),
      ),
      body: _isLoadingProducts 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFDEFF9A))) // Đang load API thì xoay xoay
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form( 
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Chọn Sản phẩm", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 10),
                  
                  // 🔴 DROPDOWN ĐỘNG: Render từ danh sách API
                  DropdownButtonFormField<int>(
                    value: _selectedProductId,
                    dropdownColor: const Color(0xFF2C2C2C),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true, fillColor: const Color(0xFF2C2C2C),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    // Map danh sách từ API thành các thẻ DropdownMenuItem
                    items: _products.map<DropdownMenuItem<int>>((product) {
                      return DropdownMenuItem<int>(
                        value: product['productId'],
                        child: Text(product['productName']),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedProductId = val),
                  ),
                  const SizedBox(height: 20),

                  const Text("Số lượng cần nhập", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Nhập số lượng...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true, fillColor: const Color(0xFF2C2C2C),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      prefixIcon: const Icon(Icons.numbers, color: Colors.grey),
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'Vui lòng nhập số lượng';
                      if (int.tryParse(val) == null || int.parse(val) <= 0) return 'Số lượng phải lớn hơn 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  const Text("Lý do nhập kho", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _reasonController,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'VD: Nhập hàng đợt 1 tháng 6...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true, fillColor: const Color(0xFF2C2C2C),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    validator: (val) => val == null || val.isEmpty ? 'Vui lòng nhập lý do' : null,
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDEFF9A),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                      ),
                      onPressed: _isLoading ? null : _submitForm,
                      child: _isLoading 
                          ? const CircularProgressIndicator(color: Colors.black)
                          : const Text('TẠO PHIẾU NGAY', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  )
                ],
              ),
            ),
          ),
    );
  }
}