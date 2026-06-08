using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models; // <-- Dòng này chính là chìa khóa giải quyết lỗi!

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class UsersController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public UsersController(WmsDbContext context)
        {
            _context = context;
        }

        // Lấy danh sách toàn bộ tài khoản trong hệ thống
        [HttpGet]
        public async Task<IActionResult> GetAllUsers()
        {
            var users = await _context.Users.ToListAsync();
            return Ok(users);
        }

        // Thêm người dùng mới vào hệ thống
        [HttpPost("Create")]
        public async Task<IActionResult> CreateUser([FromQuery] int adminId, [FromBody] User newUser)
        {
            // 🔴 1. KIỂM TRA QUYỀN ADMIN
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ Admin mới có quyền tạo tài khoản nhân sự!");

            // 2. Kiểm tra xem tên đăng nhập đã bị trùng chưa
            var exists = await _context.Users.AnyAsync(u => u.Username == newUser.Username);
            if (exists)
            {
                return BadRequest("LỖI: Tên đăng nhập này đã tồn tại trong hệ thống!");
            }

            // 3. Lưu vào database
            _context.Users.Add(newUser);
            await _context.SaveChangesAsync();

            return Ok(new { 
                message = "Thêm tài khoản thành công!", 
                userId = newUser.UserId,
                fullName = newUser.FullName
            });
        }

        // =========================================================
        // 🔴 API MỚI: BẬT / TẮT (KHÓA/MỞ) TÀI KHOẢN NHÂN VIÊN
        // =========================================================
        [HttpPut("{userId}/UpdateStatus")]
        public async Task<IActionResult> UpdateUserStatus(int userId, [FromQuery] int adminId, [FromQuery] bool isActive)
        {
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ Admin mới có quyền khóa tài khoản.");

            var user = await _context.Users.FindAsync(userId);
            if (user == null) return NotFound("Không tìm thấy tài khoản.");

            if (user.UserId == adminId) 
                return BadRequest("❌ LỖI NGỚ NGẨN: Bạn không thể tự khóa tài khoản của chính mình được!");

            bool oldStatus = user.IsActive;
            if (oldStatus == isActive) return BadRequest("Trạng thái này đã được thiết lập từ trước.");

            user.IsActive = isActive; // Đổi trạng thái

            // Ghi Audit Log có Tên Admin đàng hoàng
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "UPDATE_USER_STATUS", EventType = "UPDATE", EntityType = "User", EntityId = user.UserId, UserId = adminId,
                Notes = $"Admin '{admin.FullName}' đã {(isActive ? "MỞ KHÓA" : "KHÓA")} tài khoản '{user.Username}'.", 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"✅ Đã {(isActive ? "MỞ KHÓA" : "KHÓA")} tài khoản '{user.Username}' thành công!" });
        }

        
    }
}