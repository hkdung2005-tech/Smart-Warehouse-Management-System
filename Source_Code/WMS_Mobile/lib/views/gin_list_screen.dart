import 'package:flutter/material.dart';
import '../data/services/api_service.dart';
import 'picking_scanner_screen.dart'; // Nối sang màn hình Scanner Xuất kho

class GinListScreen extends StatefulWidget {
  final int staffId;
  const GinListScreen({super.key, required this.staffId});

  @override
  State<GinListScreen> createState() => _GinListScreenState();
}

class _GinListScreenState extends State<GinListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> pendingTasks = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => isLoading = true);
    final tasks = await _apiService.getPendingGins();
    setState(() {
      pendingTasks = tasks;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhiệm Vụ Xuất Kho (FEFO)'),
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTasks,
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : pendingTasks.isEmpty
              ? const Center(
                  child: Text(
                    '🎉 Tuyệt vời! Hiện tại không có lệnh xuất kho nào.',
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: pendingTasks.length,
                  itemBuilder: (context, index) {
                    final task = pendingTasks[index];
                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(15),
                        leading: const CircleAvatar(
                          backgroundColor: Colors.redAccent,
                          child: Icon(Icons.outbox, color: Colors.white),
                        ),
                        title: Text(
                          task['ginNumber'] ?? 'Phiếu không tên',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Lý do: ${task['reason'] ?? 'Không có lý do'}'),
                              Text('Trạng thái: ${task['status']}', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: () {
                            // 🔴 ĐIỀU HƯỚNG SANG MÀN HÌNH ĐI NHẶT HÀNG FEFO
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PickingScannerScreen(
                                  ginId: task['ginId'], 
                                  staffId: widget.staffId,
                                ),
                              ),
                            ).then((_) => _loadTasks()); // Làm mới lại danh sách khi quay về
                          },
                          child: const Text('NHẬN VIỆC', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}