using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class LocationsController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public LocationsController(WmsDbContext context)
        {
            _context = context;
        }

        // =========================================================
        // GET: api/Locations (HIỂN THỊ DANH SÁCH & SỨC CHỨA CÒN LẠI)
        // =========================================================
        [HttpGet]
        public async Task<IActionResult> GetLocations()
        {
            var locationsInfo = await _context.Locations
                .Select(l => new 
                {
                    l.LocationId,
                    l.LocationCode,
                    l.Zone,
                    l.Aisle,
                    l.Col,
                    l.Level,
                    l.Barcode,
                    l.MaxCapacity,
                    l.IsActive,
                    l.IsFrozen,
                    CurrentQuantity = _context.Inventories.Where(i => i.LocationId == l.LocationId).Sum(i => (int?)i.Quantity) ?? 0,
                    AvailableCapacity = l.MaxCapacity - (_context.Inventories.Where(i => i.LocationId == l.LocationId).Sum(i => (int?)i.Quantity) ?? 0)
                })
                .ToListAsync();

            return Ok(locationsInfo);
        }

        // =========================================================
        // POST: api/Locations (CHỈ ADMIN MỚI ĐƯỢC TẠO KỆ MỚI)
        // =========================================================
        [HttpPost]
        public async Task<IActionResult> PostLocation([FromQuery] int adminId, [FromBody] Location location)
        {
            // 🔴 1. KIỂM TRA PHÂN QUYỀN
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
            {
                return BadRequest("❌ LỖI PHÂN QUYỀN: Bạn không có quyền! Chỉ Admin mới được phép tạo Kệ hàng mới.");
            }

            // 🔴 2. CHỐNG TRÙNG MÃ KỆ & BARCODE
            var existingLocation = await _context.Locations
                .FirstOrDefaultAsync(l => l.LocationCode == location.LocationCode || l.Barcode == location.Barcode);

            if (existingLocation != null)
            {
                return BadRequest($"❌ LỖI: Mã kệ '{location.LocationCode}' hoặc Barcode '{location.Barcode}' đã tồn tại trong hệ thống. Vui lòng đặt mã khác!");
            }

            // 🔴 3. LƯU VÀO DB
            _context.Locations.Add(location);
            await _context.SaveChangesAsync();

            // 🔴 4. GHI SỔ AUDIT LOG
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "CREATE_LOCATION", EventType = "INSERT", EntityType = "Location", EntityId = location.LocationId, UserId = adminId,
                Notes = $"Admin {admin.FullName} đã tạo kệ mới: {location.LocationCode} (Sức chứa: {location.MaxCapacity}).", 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });
            await _context.SaveChangesAsync();

            return Ok(new { message = "✅ Tạo kệ hàng mới thành công!", location = location });
        }

        // =========================================================
        // PUT: CẬP NHẬT SỨC CHỨA CỦA KỆ HÀNG (CHỈ ADMIN)
        // =========================================================
        [HttpPut("{id}/UpdateCapacity")]
        public async Task<IActionResult> UpdateLocationCapacity(int id, [FromQuery] int adminId, [FromQuery] int newCapacity)
        {
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ Admin mới có quyền sửa sức chứa kệ hàng.");

            var location = await _context.Locations.FindAsync(id);
            if (location == null) return NotFound("Không tìm thấy kệ hàng này!");

            int oldCapacity = location.MaxCapacity;
            location.MaxCapacity = newCapacity;
            
            // 🔴 GHI LỊCH SỬ THAY ĐỔI
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "UPDATE_LOCATION_CAPACITY", EventType = "UPDATE", EntityType = "Location", EntityId = location.LocationId, UserId = adminId,
                Notes = $"Sửa sức chứa kệ {location.LocationCode} từ {oldCapacity} thành {newCapacity}.", 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"✅ Đã cập nhật sức chứa của kệ {location.LocationCode} thành {newCapacity} thành công!" });
        }

        // =========================================================
        // 🔴 API MỚI: QUẢN LÝ BẬT / TẮT (KHÓA/MỞ) TRẠNG THÁI KỆ HÀNG
        // =========================================================
        [HttpPut("{id}/UpdateStatus")]
        public async Task<IActionResult> UpdateLocationStatus(int id, [FromQuery] int adminId, [FromQuery] bool isActive)
        {
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ Admin mới có quyền Bật/Tắt trạng thái hoạt động của kệ hàng.");

            var location = await _context.Locations.FindAsync(id);
            if (location == null) return NotFound("Không tìm thấy kệ hàng này!");

            if (location.IsActive == isActive) 
                return BadRequest("Trạng thái này đã được thiết lập từ trước.");

            location.IsActive = isActive; 

            // 🔴 GHI AUDIT LOG
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "UPDATE_LOCATION_STATUS", EventType = "UPDATE", EntityType = "Location", EntityId = location.LocationId, UserId = adminId,
                Notes = $"Admin chuyển trạng thái kệ {location.LocationCode} sang {(isActive ? "HOẠT ĐỘNG" : "NGỪNG HOẠT ĐỘNG")}.", 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"✅ Đã {(isActive ? "MỞ LẠI" : "ĐÓNG BĂNG")} kệ {location.LocationCode} thành công!" });
        }
    }
}