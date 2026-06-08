import 'package:flutter/material.dart';
import '../data/services/api_service.dart';
import 'scc_scanner_screen.dart';

class SccListScreen extends StatefulWidget {
  final int staffId; // 🔴 ĐÃ THÊM STAFF ID TỪ MENU TRUYỀN VÀO

  const SccListScreen({super.key, required this.staffId});

  @override
  State<SccListScreen> createState() => _SccListScreenState();
}

class _SccListScreenState extends State<SccListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> activeSccs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSccs();
  }

  Future<void> _loadSccs() async {
    setState(() => isLoading = true);
    final data = await _apiService.getActiveSccs();
    if (mounted) {
      setState(() {
        activeSccs = data;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('PHIẾU CẦN KIỂM KÊ', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadSccs)
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.purple))
          : activeSccs.isEmpty
              ? const Center(
                  child: Text('🎉 Tuyệt vời!\nHiện không có phiếu kiểm kê nào.', 
                    textAlign: TextAlign.center, 
                    style: TextStyle(fontSize: 18, color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: activeSccs.length,
                  itemBuilder: (context, index) {
                    final scc = activeSccs[index];
                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(15),
                        leading: const CircleAvatar(
                          backgroundColor: Colors.purpleAccent,
                          child: Icon(Icons.inventory_rounded, color: Colors.white),
                        ),
                        title: Text(scc['sccNumber'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        subtitle: const Text('Trạng thái: ĐANG MỞ KỆ ĐẾM', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.purple),
                        onTap: () {
                          // 🔴 ĐÃ SỬA: TRUYỀN THÊM STAFF ID XUỐNG MAN HÌNH SCANNER
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SccScannerScreen(sccId: scc['sccId'], staffId: widget.staffId),
                            ),
                          ).then((_) => _loadSccs());
                        },
                      ),
                    );
                  },
                ),
    );
  }
}