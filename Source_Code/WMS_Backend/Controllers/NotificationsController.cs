using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class NotificationsController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public NotificationsController(WmsDbContext context)
        {
            _context = context;
        }

        [HttpGet("Manager")]
        public async Task<IActionResult> GetManagerNotifications()
        {
            // Lọc ra các sự kiện quan trọng để làm Thông báo
            var notifications = await _context.AuditLogs
                .Include(a => a.User)
                .Where(a => a.EventCode == "SCC_SUBMITTED" || 
                            a.EventCode == "SCC_RECOUNT_REQUESTED" ||
                            a.Notes.Contains("THIẾU") || 
                            a.Notes.Contains("DƯ") ||
                            a.Notes.Contains("từ chối"))
                .OrderByDescending(a => a.Timestamp)
                .Take(30) // Lấy 30 thông báo mới nhất
                .Select(a => new {
                    id = a.LogId,
                    timestamp = a.Timestamp,
                    eventCode = a.EventCode,
                    message = a.Notes,
                    staffName = a.User != null ? a.User.FullName : "Hệ thống"
                })
                .ToListAsync();

            return Ok(notifications);
        }
    }
}