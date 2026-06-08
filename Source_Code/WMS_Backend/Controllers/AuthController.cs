using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    // Class hứng dữ liệu username/password từ App gửi lên
    public class LoginRequest
    {
        public string Username { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
    }

    [Route("api/[controller]")]
    [ApiController]
    public class AuthController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public AuthController(WmsDbContext context)
        {
            _context = context;
        }

        [HttpPost("Login")]
        public async Task<IActionResult> Login([FromBody] LoginRequest req)
        {
            // Kiểm tra username và password trong DB
            var user = await _context.Users.FirstOrDefaultAsync(u => u.Username == req.Username && u.Password == req.Password);

            if (user == null)
            {
                // Demo nghiệp vụ: Bắn lỗi ngoại lệ 401 (Unauthorized) nếu sai thông tin
                return Unauthorized(new { message = "Sai tài khoản hoặc mật khẩu!" });
            }

            if (!user.IsActive)
            {
                // Demo nghiệp vụ: Chặn tài khoản bị khóa
                return BadRequest(new { message = "Tài khoản của bạn đã bị khóa!" });
            }

            // Đăng nhập thành công, trả về thông tin (không trả password về nhé)
            return Ok(new
            {
                userId = user.UserId,
                username = user.Username,
                fullName = user.FullName,
                role = user.Role
            });
        }

        
        // 🔴 API TẠM THỜI ĐỂ TẠO ADMIN 
        [HttpGet("CreateDefaultAdmin")]
        public async Task<IActionResult> CreateDefaultAdmin()
        {
            var adminExists = await _context.Users.AnyAsync(u => u.Username == "admin");
            if (adminExists)
            {
                return Ok(new { message = "Tài khoản admin đã có sẵn, không cần tạo thêm!" });
            }

            var adminUser = new User
            {
                Username = "admin",
                Password = "123", 
                FullName = "Quản Trị Hệ Thống",
                
                // 🔴 ĐÃ SỬA CHỖ NÀY: Dùng Enum thay vì String
                Role = UserRole.Admin, 
                
                IsActive = true
            };

            _context.Users.Add(adminUser);
            await _context.SaveChangesAsync();

            return Ok(new { message = "✅ Đã tạo tài khoản Admin thành công! (User: admin - Pass: 123)" });
        }
        
    }
}