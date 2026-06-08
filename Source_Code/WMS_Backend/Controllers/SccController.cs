using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class SccController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public SccController(WmsDbContext context)
        {
            _context = context;
        }

        // =======================================================
        // 1. TẠO PHIẾU KIỂM KÊ MỚI NHẤT
        // =======================================================
        [HttpPost("Create")]
        public async Task<IActionResult> CreateScc([FromQuery] int createdBy)
        {
            var user = await _context.Users.FindAsync(createdBy);
            
            if (user == null) 
                return NotFound("❌ Không tìm thấy người dùng này trong hệ thống.");

            if (user.Role.ToString() != "Manager")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ có Quản lý kho (Manager) mới được phép tạo Phiếu kiểm kê!");

            var scc = new StockCountCard
            {
                SccNumber = "SCC-" + DateTime.UtcNow.ToString("yyyyMMdd-HHmmss"),
                CreatedBy = createdBy,
                Status = "PENDING"
            };
            _context.StockCountCards.Add(scc);
            await _context.SaveChangesAsync();
            
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "CREATE_SCC", EventType = "INSERT", EntityType = "StockCountCard", EntityId = scc.SccId, UserId = createdBy,
                Notes = $"Quản lý {user.FullName} tạo phiếu kiểm kê nháp.", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });
            await _context.SaveChangesAsync();

            return Ok(new { message = "✅ Tạo phiếu kiểm kê thành công", sccId = scc.SccId });
        }

       // =======================================================
        // 2. QUẢN LÝ BẮT ĐẦU KIỂM KÊ
        // =======================================================
        [HttpPost("{sccId}/Start")]
        public async Task<IActionResult> StartCount(int sccId, [FromQuery] int managerId, [FromQuery] string? locationCode = null, [FromQuery] int? productId = null)
        {
            var manager = await _context.Users.FindAsync(managerId);
            if (manager == null || manager.Role.ToString() != "Manager") return BadRequest("LỖI: Chỉ Quản lý mới được quyền Bắt đầu kiểm kê.");

            var scc = await _context.StockCountCards.FindAsync(sccId);
            if (scc == null) return NotFound("Không tìm thấy phiếu kiểm kê.");

            var query = _context.Inventories.Include(i => i.Location).Where(i => i.Quantity > 0).AsQueryable();

            if (!string.IsNullOrEmpty(locationCode))
                query = query.Where(i => i.Location != null && i.Location.LocationCode == locationCode);
            
            if (productId.HasValue)
                query = query.Where(i => i.ProductId == productId.Value);

            var currentInventory = await query.ToListAsync();

            if (!currentInventory.Any()) 
                return BadRequest("❌ KHÔNG TÌM THẤY: Không có hàng hóa nào trong kho khớp với kệ hoặc sản phẩm bạn vừa chọn!");

            var frozenLocations = currentInventory
                .Where(i => i.Location != null && i.Location.IsFrozen)
                .Select(i => i.Location!.LocationCode)
                .Distinct()
                .ToList();

            if (frozenLocations.Any())
                return BadRequest($"❌ XUNG ĐỘT: Không thể bắt đầu! Các kệ [{string.Join(", ", frozenLocations)}] ĐANG BỊ KHÓA bởi một đợt kiểm kê khác. Vui lòng đợi hoàn tất!");

            foreach (var inv in currentInventory)
            {
                if (inv.Location != null) inv.Location.IsFrozen = true;

                var sccItem = new StockCountItem
                {
                    SccId = sccId, LocationId = inv.LocationId, ProductId = inv.ProductId, BatchId = inv.BatchId,
                    SystemQty = inv.Quantity, CountedQty = 0, Status = "PENDING"
                };
                _context.StockCountItems.Add(sccItem);
            }

            scc.Status = "IN_PROGRESS";

            _context.AuditLogs.Add(new AuditLog {
                EventCode = "START_SCC", EventType = "UPDATE", EntityType = "StockCountCard", EntityId = scc.SccId, UserId = managerId,
                Notes = $"Quản lý {manager.FullName} bắt đầu kiểm kê. Hệ thống đã khóa tạm thời {currentInventory.Count} kệ hàng chờ đếm.", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"✅ Đã chốt phạm vi! Khóa {currentInventory.Count} lô hàng và kích hoạt chế độ đếm mù." });
        }

        // =======================================================
        // 3. APP MOBILE: LẤY DANH SÁCH ĐỂ ĐẾM MÙ
        // =======================================================
        [HttpGet("{sccId}/BlindCountList")]
        public async Task<IActionResult> GetBlindCountList(int sccId)
        {
            var items = await _context.StockCountItems
                .Include(i => i.Location)
                .Include(i => i.Product)
                .Include(i => i.Batch)
                .Where(i => i.SccId == sccId)
                .Select(i => new {
                    i.SccItemId,
                    LocationCode = i.Location!.LocationCode,
                    ProductName = i.Product!.ProductName,
                    LotNumber = i.Batch!.LotNumber,
                    i.Status,
                    i.CountedQty 
                })
                .ToListAsync();

            return Ok(items);
        }

        // =======================================================
        // 4. APP MOBILE: GỬI KẾT QUẢ ĐẾM THỰC TẾ
        // =======================================================
        [HttpPost("SubmitCount")]
        public async Task<IActionResult> SubmitCount([FromQuery] int sccItemId, [FromQuery] int actualQty, [FromQuery] int staffId)
        {
            var staff = await _context.Users.FindAsync(staffId);
            if (staff == null) return BadRequest("Lỗi: Không xác định được nhân viên thực hiện.");

            var item = await _context.StockCountItems.Include(i => i.Location).FirstOrDefaultAsync(i => i.SccItemId == sccItemId);
            if (item == null) return NotFound("Không tìm thấy dòng kiểm kê này.");

            item.CountedQty = actualQty;
            item.Status = "COUNTED";
            item.Variance = actualQty - item.SystemQty; 

            _context.AuditLogs.Add(new AuditLog {
                EventCode = "SUBMIT_COUNT", EventType = "UPDATE", EntityType = "StockCountItem", EntityId = sccItemId, UserId = staffId,
                Notes = $"Nhân viên {staff.FullName} vừa báo cáo đếm được {actualQty} sản phẩm tại kệ {item.Location?.LocationCode}.", 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = "Đã ghi nhận số lượng thực tế." });
        }

        // =======================================================
        // 5. QUẢN LÝ: CHỐT KIỂM KÊ (CÓ CHECK LUẬT 2% VÀ AUDIT LOG)
        // =======================================================
        [HttpPost("{sccId}/Complete")]
        public async Task<IActionResult> CompleteCount(int sccId, [FromQuery] int managerId, [FromQuery] string? auditNote = null)
        {
            var manager = await _context.Users.FindAsync(managerId);
            if (manager == null || manager.Role.ToString() != "Manager") return BadRequest("Chỉ Quản lý mới có quyền chốt phiếu!");

            var scc = await _context.StockCountCards.FindAsync(sccId);
            if (scc == null) return NotFound("Lỗi phiếu.");

            var items = await _context.StockCountItems.Include(i => i.Location).Where(i => i.SccId == sccId).ToListAsync();

            bool requiresManualReview = false;
            foreach (var item in items)
            {
                if (item.SystemQty > 0)
                {
                    double variancePercentage = (Math.Abs((double)item.Variance) / item.SystemQty) * 100;
                    if (variancePercentage > 2) 
                    {
                        requiresManualReview = true;
                        break; 
                    }
                }
                else if (item.Variance != 0) 
                {
                    requiresManualReview = true;
                    break;
                }
            }

            if (requiresManualReview && string.IsNullOrWhiteSpace(auditNote))
            {
                return BadRequest("❌ TỪ CHỐI DUYỆT: Phát hiện độ lệch hàng hóa vượt ngưỡng 2% (hoặc mất hàng không rõ lý do). Hệ thống bắt buộc Quản lý phải nhập lý do giải trình vào ô 'auditNote' để lưu Audit Log!");
            }

            foreach (var item in items)
            {
                if (item.Location != null) item.Location.IsFrozen = false; 

                if (item.Variance != 0)
                {
                    var inv = await _context.Inventories.FirstOrDefaultAsync(i => 
                        i.LocationId == item.LocationId && 
                        i.ProductId == item.ProductId && 
                        i.BatchId == item.BatchId);
                        
                    if (inv != null) inv.Quantity = item.CountedQty; 
                }
            }

            scc.Status = "COMPLETED";
            scc.CompletedAt = DateTime.UtcNow;
            
            if (!string.IsNullOrWhiteSpace(auditNote))
            {
                scc.Status = $"COMPLETED - Note: {auditNote}";
            }

            // 🔴 ĐÃ GẮN TÊN QUẢN LÝ
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "COMPLETE_SCC", EventType = "UPDATE", EntityType = "StockCountCard", EntityId = scc.SccId, UserId = managerId,
                Notes = $"Quản lý {manager.FullName} chốt kết quả kiểm kê và mở khóa kệ. " + (!string.IsNullOrWhiteSpace(auditNote) ? $"Ghi chú kiểm toán: {auditNote}" : "Không có chênh lệch bất thường."), 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });
            
            await _context.SaveChangesAsync();
            return Ok(new { message = "🎉 HOÀN TẤT KIỂM KÊ! Hệ thống đã chấp nhận, mọi chênh lệch đã được cập nhật và kệ đã được mở khóa." });
        }

        // =======================================================
        // 6. APP MOBILE: LẤY DANH SÁCH PHIẾU ĐANG CẦN KIỂM KÊ
        // =======================================================
        [HttpGet("Active")]
        public async Task<IActionResult> GetActiveSccs()
        {
            var sccs = await _context.StockCountCards
                .Where(s => s.Status == "IN_PROGRESS") 
                .OrderByDescending(s => s.CreatedAt)
                .Select(s => new {
                    s.SccId,
                    s.SccNumber,
                    s.CreatedAt
                })
                .ToListAsync();

            return Ok(sccs);
        }

        // =======================================================
        // 7. QUẢN LÝ: LẤY DANH SÁCH TẤT CẢ PHIẾU SCC
        // =======================================================
        [HttpGet]
        public async Task<IActionResult> GetAllSccs()
        {
            var sccs = await _context.StockCountCards
                .OrderByDescending(s => s.CreatedAt)
                .ToListAsync();
            return Ok(sccs);
        }

        // =======================================================
        // 8. QUẢN LÝ: XEM KẾT QUẢ ĐỂ CHỐT (Thấy cả chênh lệch)
        // =======================================================
        [HttpGet("{sccId}/Review")]
        public async Task<IActionResult> GetSccReview(int sccId)
        {
            var items = await _context.StockCountItems
                .Include(i => i.Location)
                .Include(i => i.Product)
                .Where(i => i.SccId == sccId)
                .Select(i => new {
                    i.SccItemId,
                    LocationCode = i.Location!.LocationCode,
                    ProductName = i.Product!.ProductName,
                    i.SystemQty,
                    i.CountedQty,
                    i.Variance,
                    i.Status
                })
                .ToListAsync();
            return Ok(items);
        }

        // =======================================================
        // 9. NHÂN VIÊN: NỘP KẾT QUẢ KIỂM KÊ (CHUYỂN TRẠNG THÁI CHỜ DUYỆT)
        // =======================================================
        [HttpPost("{sccId}/SubmitToManager")]
        public async Task<IActionResult> SubmitToManager(int sccId, [FromQuery] int staffId)
        {
            var staff = await _context.Users.FindAsync(staffId);
            if (staff == null) return BadRequest("Lỗi: Không xác định được nhân viên nộp kết quả.");

            var scc = await _context.StockCountCards.FindAsync(sccId);
            if (scc == null) return NotFound("Không tìm thấy Phiếu kiểm kê.");
            if (scc.Status != "IN_PROGRESS") return BadRequest("Phiếu không ở trạng thái đang đếm.");

            var uncountedItems = await _context.StockCountItems
                .Where(i => i.SccId == sccId && i.Status == "PENDING")
                .AnyAsync();

            if (uncountedItems) 
                return BadRequest("❌ LỖI: Vẫn còn kệ hàng/sản phẩm chưa được đếm. Bạn phải đếm hết mới được nộp!");

            scc.Status = "REVIEW_REQUIRED"; 

            _context.AuditLogs.Add(new AuditLog {
                EventCode = "SCC_SUBMITTED", EventType = "UPDATE", EntityType = "StockCountCard", EntityId = scc.SccId, UserId = staffId,
                Notes = $"Nhân viên {staff.FullName} đã đếm xong toàn bộ và nộp kết quả lên Quản lý.", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });
            await _context.SaveChangesAsync();

            return Ok(new { message = "✅ Đã nộp kết quả kiểm kê cho Quản lý thành công!" });
        }

        // =======================================================
        // 10. QUẢN LÝ: YÊU CẦU ĐẾM LẠI
        // =======================================================
        [HttpPost("{sccId}/RequestRecount")]
        public async Task<IActionResult> RequestRecount(int sccId, [FromQuery] int managerId, [FromQuery] string reason)
        {
            var manager = await _context.Users.FindAsync(managerId);
            if (manager == null || manager.Role.ToString() != "Manager") return BadRequest("Chỉ Quản lý mới có quyền yêu cầu đếm lại!");

            var scc = await _context.StockCountCards.FindAsync(sccId);
            if (scc == null) return NotFound("Không tìm thấy phiếu kiểm kê.");

            if (scc.Status != "REVIEW_REQUIRED") return BadRequest("Chỉ có thể yêu cầu đếm lại khi phiếu đang chờ duyệt.");

            if (string.IsNullOrWhiteSpace(reason)) return BadRequest("Bắt buộc phải nhập lý do yêu cầu đếm lại để báo cho nhân viên!");

            scc.Status = "IN_PROGRESS";

            var items = await _context.StockCountItems.Where(i => i.SccId == sccId).ToListAsync();
            foreach(var item in items) {
                item.Status = "PENDING";
                item.CountedQty = 0;
                item.Variance = 0;
            }

            // 🔴 ĐÃ GẮN TÊN QUẢN LÝ
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "SCC_RECOUNT_REQUESTED", EventType = "WARNING", EntityType = "StockCountCard", EntityId = scc.SccId, UserId = managerId,
                Notes = $"Quản lý {manager.FullName} TỪ CHỐI kết quả đếm và yêu cầu đếm lại. Lý do: {reason}", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = "⚠️ Đã trả phiếu về cho nhân viên đếm lại!" });
        }
    }
}