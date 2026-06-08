# ĐỒ ÁN: HỆ THỐNG QUẢN LÝ KHO (WMS)
Lưu ý: Project này sử dụng SQL Server để quản lý toàn bộ dữ liệu, KHÔNG sử dụng Firebase
## 1. Công nghệ & Phiên bản sử dụng
- **Mobile App:** Flutter (Version 3.41.3) / Dart (Version 3.11.1)
- **Backend API:** ASP.NET Core (Version 10.0)
- **Cơ sở dữ liệu:** Microsoft SQL Server
- **Web Admin:** HTML, CSS, JavaScript thuần và Bootstrap 5

## 2. Các Package / Dependency đã sử dụng
**Bên phía Flutter (Mobile):**
- `http`: Giao tiếp với Backend API.
- `shared_preferences`: Lưu trữ Token và phiên đăng nhập.
- `url_launcher`: Hỗ trợ mở Deep Link (gọi điện, mở ứng dụng tin nhắn SMS khẩn cấp, mở Google Maps).
- `google_fonts`: Tùy chỉnh font chữ giao diện.

**Bên phía Backend (C# .NET):**
- `Microsoft.EntityFrameworkCore.SqlServer`
- `Microsoft.EntityFrameworkCore.Tools`
- `Microsoft.AspNetCore.Authentication.JwtBearer`

## 3. Hướng dẫn cài đặt và chạy Project 
### Bước 1: Khởi tạo Cơ sở dữ liệu (SQL Server)
1. Mở SQL Server Management Studio (SSMS).
2. Mở file script đã đính kèm tại đường dẫn: `Database/WMS_Database.sql`.
3. Bấm **Execute** để chạy script. (Script này đã cấu hình "Schema and data", bao gồm đầy đủ cấu trúc bảng và toàn bộ dữ liệu mẫu cần thiết để hệ thống hoạt động).
4. **File cấu hình kết nối:** Mở file `Source_Code/WMS_Backend/appsettings.json`. Sửa lại chuỗi kết nối `DefaultConnection` cho khớp với `Server Name` trên máy.

### Bước 2: Khởi chạy Backend API
1. Mở Terminal tại thư mục `Source_Code/WMS_Backend`.
2. Khởi động server bằng lệnh:
   `dotnet run`
3. Đảm bảo API đang lắng nghe tại cổng 5240 (VD: http://localhost:5240).

### Bước 3: Khởi chạy Mobile App
1. Mở Terminal tại thư mục `Source_Code/WMS_Mobile`.
2. Tải các package cần thiết:
   `flutter pub get`
3. Lưu ý cấu hình IP: Để App kết nối được API, vui lòng mở file lib/data/services/api_service.dart. Nếu chạy trên thiết bị thật, vui lòng đổi IP 10.0.2.2 ở biến baseUrl thành địa chỉ IPv4 mạng LAN của máy tính đang chạy Backend.
4. Chạy ứng dụng:
   `flutter run`

### Bước 4: Khởi chạy Web Admin
1. Mở thư mục `Source_Code/Admin_Web`.
2. Chạy file `admin_dashboard.html` bằng Live Server trên VS Code hoặc mở trực tiếp trên trình duyệt.

## 4. Tài khoản Test Mẫu (Đã có sẵn trong Database)
Có thể sử dụng các tài khoản sau để test đầy đủ các chức năng:
- **Tài khoản Quản lý (App):** `ql1` / Mật khẩu: `123`
- **Tài khoản Quản lý (App):** `ql2` / Mật khẩu: `123`                         
- **Tài khoản Nhân viên (App):** `dungstaff` / Mật khẩu: `123`
- **Tài khoản Nhân viên (App):** `nv2` / Mật khẩu: `123`