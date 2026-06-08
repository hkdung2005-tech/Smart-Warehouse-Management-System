import 'package:flutter/material.dart';
import '../data/services/api_service.dart';
import '../data/models/user_model.dart';
import 'home_screen.dart';
import 'manager_main_screen.dart'; // Đã mở comment để dùng màn hình Manager

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>(); 
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final ApiService _apiService = ApiService();
  
  bool _isLoading = false;
  bool _obscurePassword = true;

  void _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      UserModel? user = await _apiService.login(_userController.text.trim(), _passController.text.trim());
      
      if (user != null) { 
        if (user.role == "Staff") {
          Navigator.pushReplacement(
            context, 
            MaterialPageRoute(
              builder: (context) => HomeScreen(
                staffName: user.fullName, 
                staffId: user.userId,
              ),
            ),
          );
        } else if (user.role == "Manager") {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("🎉 Chào sếp ${user.fullName}!"), backgroundColor: Colors.green)
          );
          
          // 🔴 ĐÃ SỬA LỖI Ở ĐÂY: Truyền thêm managerId: user.userId
          Navigator.pushReplacement(
            context, 
            MaterialPageRoute(
              builder: (context) => ManagerMainScreen(
                managerName: user.fullName,
                managerId: user.userId, // NÓ ĐÒI CÁI NÀY NÈ
              )
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception: ", "")), 
          backgroundColor: Colors.redAccent, 
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212), 
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Form( 
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.warehouse_rounded, size: 100, color: Color(0xFFDEFF9A)),
                const SizedBox(height: 20),
                const Text(
                  "WMS SYSTEM", 
                  style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2),
                ),
                const SizedBox(height: 40),
                
                TextFormField(
                  controller: _userController, 
                  style: const TextStyle(color: Colors.white), 
                  decoration: InputDecoration(
                    labelText: 'Tên đăng nhập', 
                    labelStyle: const TextStyle(color: Colors.grey), 
                    prefixIcon: const Icon(Icons.person, color: Colors.grey),
                    enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.grey), borderRadius: BorderRadius.circular(15)),
                    focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFDEFF9A)), borderRadius: BorderRadius.circular(15)),
                    errorBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.redAccent), borderRadius: BorderRadius.circular(15)),
                    focusedErrorBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.redAccent), borderRadius: BorderRadius.circular(15)),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập tài khoản!';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                
                TextFormField(
                  controller: _passController, 
                  obscureText: _obscurePassword, 
                  style: const TextStyle(color: Colors.white), 
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu', 
                    labelStyle: const TextStyle(color: Colors.grey), 
                    prefixIcon: const Icon(Icons.lock, color: Colors.grey),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.grey), borderRadius: BorderRadius.circular(15)),
                    focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFFDEFF9A)), borderRadius: BorderRadius.circular(15)),
                    errorBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.redAccent), borderRadius: BorderRadius.circular(15)),
                    focusedErrorBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.redAccent), borderRadius: BorderRadius.circular(15)),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Vui lòng nhập mật khẩu!';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDEFF9A), 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isLoading 
                        ? const CircularProgressIndicator(color: Colors.black) 
                        : const Text("ĐĂNG NHẬP", style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}