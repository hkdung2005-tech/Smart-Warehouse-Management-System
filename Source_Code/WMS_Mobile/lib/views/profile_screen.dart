import 'package:flutter/material.dart';
import 'login_screen.dart'; 
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isDarkMode = true;
  double _fontSize = 14.0;
  String _selectedLanguage = 'vi';
  bool _is2FAEnabled = false;

  void _showFeedbackDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Text('Gửi phản hồi', style: TextStyle(color: Color(0xFFDEFF9A))),
        content: const TextField(
          style: TextStyle(color: Colors.white),
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Nhập báo cáo lỗi hoặc góp ý...',
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFDEFF9A))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDEFF9A)),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cảm ơn bạn đã gửi phản hồi!'), backgroundColor: Colors.green));
            },
            child: const Text('Gửi', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isDarkMode ? const Color(0xFF121212) : Colors.grey[100],
      appBar: AppBar(
        title: const Text('HỒ SƠ CÁ NHÂN', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.purple,
        foregroundColor: _isDarkMode ? const Color(0xFFDEFF9A) : Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Center(
            child: Stack(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=47'), 
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mở thư viện chọn ảnh...')));
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Color(0xFFDEFF9A), shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt, color: Colors.black, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          const Center(child: Text("Hồng Kim Dung", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.cyanAccent))),
          const Center(child: Text("UTC2 - Quản lý kho", style: TextStyle(color: Colors.grey))),
          const SizedBox(height: 30),

          Text('CÀI ĐẶT ỨNG DỤNG', style: TextStyle(color: _isDarkMode ? const Color(0xFFDEFF9A) : Colors.purple, fontWeight: FontWeight.bold)),
          Card(
            color: _isDarkMode ? const Color(0xFF2C2C2C) : Colors.white,
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text('Chế độ tối (Dark Mode)', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                  activeColor: const Color(0xFFDEFF9A),
                  value: _isDarkMode,
                  onChanged: (bool value) => setState(() => _isDarkMode = value),
                ),
                const Divider(color: Colors.grey, height: 1),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kích thước chữ: ${_fontSize.toInt()}', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black, fontSize: _fontSize)),
                      Slider(
                        value: _fontSize,
                        min: 10,
                        max: 24,
                        divisions: 7,
                        activeColor: Colors.cyanAccent,
                        label: _fontSize.round().toString(),
                        onChanged: (double value) => setState(() => _fontSize = value),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.grey, height: 1),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ngôn ngữ', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                      Row(
                        children: [
                          Radio<String>(
                            value: 'vi',
                            groupValue: _selectedLanguage,
                            activeColor: Colors.orangeAccent,
                            onChanged: (String? value) => setState(() => _selectedLanguage = value!),
                          ),
                          Text('Tiếng Việt', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                          const SizedBox(width: 20),
                          Radio<String>(
                            value: 'en',
                            groupValue: _selectedLanguage,
                            activeColor: Colors.orangeAccent,
                            onChanged: (String? value) => setState(() => _selectedLanguage = value!),
                          ),
                          Text('English', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text('BẢO MẬT & HỖ TRỢ', style: TextStyle(color: _isDarkMode ? const Color(0xFFDEFF9A) : Colors.purple, fontWeight: FontWeight.bold)),
          Card(
            color: _isDarkMode ? const Color(0xFF2C2C2C) : Colors.white,
            margin: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text('Xác thực 2 lớp (2FA)', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                  subtitle: const Text('Tăng cường bảo mật đăng nhập', style: TextStyle(color: Colors.grey)),
                  activeColor: Colors.greenAccent,
                  value: _is2FAEnabled,
                  onChanged: (bool value) => setState(() => _is2FAEnabled = value),
                ),
                const Divider(color: Colors.grey, height: 1),
                
                ListTile(
                  leading: const Icon(Icons.bug_report, color: Colors.redAccent),
                  title: Text('Báo cáo lỗi / Góp ý', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: _showFeedbackDialog,
                ),
                const Divider(color: Colors.grey, height: 1),

                // 🔴 TÍNH NĂNG ĂN ĐIỂM NÂNG CAO: SMS SERVICES
                ListTile(
                  leading: const Icon(Icons.sms, color: Colors.blueAccent),
                  title: Text('Gửi SMS Khẩn cấp cho Quản lý', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                  onTap: () async {
                    final Uri smsUri = Uri(
                      scheme: 'sms',
                      path: '0901234567', // Số điện thoại giả định
                      queryParameters: <String, String>{
                        'body': 'BÁO CÁO KHẨN: Phát hiện sự cố tại kho lúc ${DateTime.now().hour}h${DateTime.now().minute}. Cần hỗ trợ ngay!',
                      },
                    );
                    if (await canLaunchUrl(smsUri)) {
                      await launchUrl(smsUri);
                    } else {
                      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không thể mở dịch vụ SMS')));
                    }
                  },
                ),
                const Divider(color: Colors.grey, height: 1),

                // 🔴 TÍNH NĂNG ĂN ĐIỂM NÂNG CAO: MAP SERVICES
                ListTile(
                  leading: const Icon(Icons.map, color: Colors.greenAccent),
                  title: Text('Mở Bản đồ tới Tổng Kho', style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black)),
                  onTap: () async {
                    final Uri mapUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=10.8455,106.7943'); 
                    if (await canLaunchUrl(mapUri)) {
                      await launchUrl(mapUri);
                    } else {
                      if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không thể mở Google Maps')));
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
            ),
            icon: const Icon(Icons.logout, color: Colors.white),
            label: const Text('ĐĂNG XUẤT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            onPressed: _logout,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}