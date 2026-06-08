using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class AuditLogsController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public AuditLogsController(WmsDbContext context)
        {
            _context = context;
        }

        // =======================================================
        // 1. XEM TOÀN BỘ NHẬT KÝ HỆ THỐNG (MỚI NHẤT LÊN ĐẦU)
        // =======================================================
        [HttpGet]
        public async Task<IActionResult> GetAllLogs()
        {
            if (_context.AuditLogs == null) return NotFound("Hệ thống chưa cấu hình bảng AuditLogs.");

            var logs = await _context.AuditLogs
                .Include(a => a.User) // Lấy thêm thông tin người dùng
                .OrderByDescending(a => a.Timestamp)
                .Select(a => new
                {
                    a.LogId,
                    Thời_Gian = a.Timestamp.ToString("dd/MM/yyyy HH:mm:ss"),
                    Người_Thực_Hiện = a.User != null ? a.User.FullName : "Hệ Thống Tự Động",
                    Mã_Sự_Kiện = a.EventCode,
                    Loại_Sự_Kiện = a.EventType,
                    Đối_Tượng = a.EntityType,
                    ID_Đối_Tượng = a.EntityId,
                    Ghi_Chú = a.Notes
                })
                .ToListAsync();

            return Ok(logs);
        }

        // =======================================================
        // 2. LỌC NHẬT KÝ THEO TỪNG NHÂN VIÊN
        // =======================================================
        [HttpGet("User/{userId}")]
        public async Task<IActionResult> GetLogsByUser(int userId)
        {
            if (_context.AuditLogs == null) return NotFound("Hệ thống chưa cấu hình bảng AuditLogs.");

            var logs = await _context.AuditLogs
                .Include(a => a.User)
                .Where(a => a.UserId == userId)
                .OrderByDescending(a => a.Timestamp)
                .Select(a => new
                {
                    a.LogId,
                    Thời_Gian = a.Timestamp.ToString("dd/MM/yyyy HH:mm:ss"),
                    Người_Thực_Hiện = a.User!.FullName,
                    Hành_Động = a.EventCode,
                    Chi_Tiết = a.Notes
                })
                .ToListAsync();

            if (!logs.Any()) return NotFound($"Không có lịch sử hoạt động nào của User ID = {userId}");

            return Ok(logs);
        }
    }
}