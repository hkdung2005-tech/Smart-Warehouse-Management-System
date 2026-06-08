import 'package:flutter/material.dart';
import 'login_screen.dart'; // Để dùng cho chức năng Đăng xuất
import 'manager_tasks_screen.dart';
import 'notifications_screen.dart';
import 'manager_dashboard_screen.dart';
import 'profile_screen.dart';

class ManagerMainScreen extends StatefulWidget {
  final String managerName;
  final int managerId; 
  
  const ManagerMainScreen({Key? key, required this.managerName, required this.managerId}) : super(key: key);

  @override
  State<ManagerMainScreen> createState() => _ManagerMainScreenState();
}

class _ManagerMainScreenState extends State<ManagerMainScreen> {
  int _currentIndex = 0;

  // 3 Màn hình con sẽ được nhúng vào đây
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const ManagerDashboardScreen(), // 🔴 ĐÃ THAY THẾ Ở ĐÂY
      ManagerTasksScreen(managerId: widget.managerId), 
      const ProfileScreen(),
    ];
  }

  // Hàm tạo giao diện tạm thời
  Widget _buildTempScreen(String title) {
    return Center(
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, color: Colors.white70),
        textAlign: TextAlign.center,
      ),
    );
  }

  // Xử lý đăng xuất
  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212), // Dark Theme
      
      // 1️⃣ ĂN ĐIỂM: Top App Bar
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        title: Text(
          _currentIndex == 0 ? "DASHBOARD" : _currentIndex == 1 ? "QUẢN LÝ PHIẾU" : "CÁ NHÂN",
          style: const TextStyle(color: Color(0xFFDEFF9A), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFDEFF9A)), // Màu icon menu
        
        // 🔴 ĐÃ THÊM: NÚT CHUÔNG THÔNG BÁO Ở GÓC PHẢI
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active, color: Color(0xFFDEFF9A)), 
            tooltip: 'Xem thông báo',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationsScreen()),
              );
            },
          ),
          const SizedBox(width: 10), // Căn lề một chút cho đẹp
        ],
      ),

      // 2️⃣ ĂN ĐIỂM: Drawer (Menu vuốt từ cạnh trái)
      drawer: Drawer(
        backgroundColor: const Color(0xFF1E1E1E),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF2C2C2C)),
              accountName: Text(widget.managerName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFDEFF9A))),
              accountEmail: const Text("Quản lý kho", style: TextStyle(color: Colors.white70)),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Color(0xFFDEFF9A),
                child: Icon(Icons.person, size: 40, color: Colors.black),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Colors.white70),
              title: const Text('Cài đặt hệ thống', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context), // Đóng Drawer
            ),
            ListTile(
              leading: const Icon(Icons.feedback_outlined, color: Colors.white70),
              title: const Text('Gửi Feedback', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(context),
            ),
            const Divider(color: Colors.grey),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Đăng xuất', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: _logout, // Gọi hàm Đăng xuất
            ),
          ],
        ),
      ),

      // 3️⃣ ĂN ĐIỂM: Body hiển thị nội dung theo Tab
      body: _screens[_currentIndex],

      // 4️⃣ ĂN ĐIỂM: Bottom Navigation Bar
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1E1E1E),
        selectedItemColor: const Color(0xFFDEFF9A),
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index; // Chuyển tab
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment), label: 'Phiếu Kho'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Cá nhân'),
        ],
      ),
    );
  }
}