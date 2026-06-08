import 'package:flutter/material.dart';
import 'grn_list_screen.dart';
import 'gin_list_screen.dart';
import 'scc_list_screen.dart'; // 🔴 ĐÃ SỬA: Import màn hình Danh sách Kiểm kê
import 'login_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  final String staffName;
  final int staffId;

  const HomeScreen({super.key, required this.staffName, required this.staffId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      
      // 🔴 Nút menu 3 gạch ở góc trái (nếu bạn muốn vuốt mở menu)
      appBar: AppBar(
        title: Text('Xin chào, $staffName'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          // 🔴 Nút Cá nhân (Thay cho nút Đăng xuất cũ)
          IconButton(
            icon: const Icon(Icons.account_circle, color: Color(0xFFDEFF9A), size: 30),
            tooltip: 'Hồ sơ cá nhân',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
            },
          ),
        ],
      ),

      // 🔴 CHÈN THÊM DRAWER (MENU VUỐT CẠNH TRÁI)
      drawer: Drawer(
        backgroundColor: const Color(0xFF1E1E1E),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF2C2C2C)),
              accountName: Text(staffName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFDEFF9A))),
              accountEmail: const Text("Nhân viên kho", style: TextStyle(color: Colors.white70)),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Color(0xFFDEFF9A),
                child: Icon(Icons.person, size: 40, color: Colors.black),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Colors.white70),
              title: const Text('Cài đặt hệ thống', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.feedback_outlined, color: Colors.white70),
              title: const Text('Gửi Feedback', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
              },
            ),
          ],
        ),
      ),
      body: SingleChildScrollView( // Thêm cuộn lỡ màn hình đt nhỏ
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // =========================
            // NÚT 1: NHẬP KHO (GRN)
            // =========================
            GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => GrnListScreen(staffName: staffName, staffId: staffId)));
              },
              child: Container(
                width: double.infinity, height: 130,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.blueAccent, Colors.lightBlue]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.input, size: 50, color: Colors.white),
                    SizedBox(height: 10),
                    Text('NHẬP KHO (GRN)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // =========================
            // NÚT 2: XUẤT KHO (FEFO)
            // =========================
            GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => GinListScreen(staffId: staffId)));
              },
              child: Container(
                width: double.infinity, height: 130,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.redAccent, Colors.orangeAccent]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.outbox, size: 50, color: Colors.white),
                    SizedBox(height: 10),
                    Text('XUẤT KHO (FEFO)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // =========================
            // NÚT 3: KIỂM KÊ KHO (SCC)
            // =========================
            GestureDetector(
              onTap: () {
                // 🔴 ĐÃ SỬA: Xóa chữ const và truyền tham số staffId vào SccListScreen
                Navigator.push(context, MaterialPageRoute(builder: (context) => SccListScreen(staffId: staffId)));
              },
              child: Container(
                width: double.infinity, height: 130,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.purple, Colors.deepPurpleAccent]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inventory, size: 50, color: Colors.white),
                    SizedBox(height: 10),
                    Text('KIỂM KÊ (SCC)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}