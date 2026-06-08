import 'package:flutter/material.dart';
import '../data/services/api_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => isLoading = true);
    final data = await _apiService.getManagerNotifications();
    if (mounted) {
      setState(() {
        notifications = data;
        isLoading = false;
      });
    }
  }

  // Hàm để lấy Icon và Màu sắc tùy theo loại thông báo
  Widget _getNotificationIcon(String eventCode, String message) {
    if (eventCode == 'SCC_SUBMITTED') {
      return const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.check_circle, color: Colors.white));
    } else if (eventCode == 'SCC_RECOUNT_REQUESTED') {
      return const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.loop, color: Colors.white));
    } else if (message.contains("THIẾU")) {
      return const CircleAvatar(backgroundColor: Colors.redAccent, child: Icon(Icons.warning, color: Colors.white));
    } else if (message.contains("DƯ")) {
      return const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.add_box, color: Colors.white));
    } else {
      return const CircleAvatar(backgroundColor: Colors.grey, child: Icon(Icons.notifications, color: Colors.white));
    }
  }

  // Hàm format lại thời gian cho đẹp (VD: "2026-06-05 10:20")
  String _formatDate(String timestamp) {
    try {
      DateTime dt = DateTime.parse(timestamp).toLocal();
      return "${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return timestamp;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text('🔔 Thông báo hệ thống'),
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: const Color(0xFFDEFF9A), // Màu vàng chanh quen thuộc
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadNotifications)
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFDEFF9A)))
          : notifications.isEmpty
              ? const Center(child: Text("Không có thông báo nào.", style: TextStyle(color: Colors.white70)))
              : RefreshIndicator(
                  color: const Color(0xFFDEFF9A),
                  backgroundColor: const Color(0xFF2C2C2C),
                  onRefresh: _loadNotifications,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      var notif = notifications[index];
                      return Card(
                        color: const Color(0xFF2C2C2C),
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(15),
                          leading: _getNotificationIcon(notif['eventCode'], notif['message']),
                          title: Text(notif['message'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("👤 ${notif['staffName']}", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                Text("🕒 ${_formatDate(notif['timestamp'])}", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}