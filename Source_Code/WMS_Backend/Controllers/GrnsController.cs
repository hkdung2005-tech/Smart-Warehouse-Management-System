using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class GrnsController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public GrnsController(WmsDbContext context)
        {
            _context = context;
        }

        [HttpPost("Create")]
        public async Task<IActionResult> CreateGrn([FromBody] Grn newGrn)
        {
            var creator = await _context.Users.FindAsync(newGrn.CreatedById);
            if (creator == null || creator.Role.ToString() != "Manager")
                return BadRequest("LỖI: Bạn không có quyền tạo phiếu! Chỉ Quản lý mới được phép thực hiện.");

            if (newGrn.GrnDetails != null && newGrn.GrnDetails.Any())
            {
                foreach (var detail in newGrn.GrnDetails)
                {
                    var product = await _context.Products.FindAsync(detail.ProductId);
                    if (product == null) return BadRequest($"LỖI: Sản phẩm ID = {detail.ProductId} chưa khai báo.");
                    if (!product.IsActive) return BadRequest($"❌ TỪ CHỐI TẠO PHIẾU: Sản phẩm '{product.ProductName}' đang bị ĐÓNG BĂNG.");
                }
            }

            newGrn.GrnNumber = "GRN-" + DateTime.UtcNow.ToString("yyyyMMdd-HHmmss");
            newGrn.Status = "DRAFT"; 
            newGrn.CreatedDate = DateTime.UtcNow;
            
            _context.Grns.Add(newGrn);
            await _context.SaveChangesAsync(); 

            _context.AuditLogs.Add(new AuditLog {
                EventCode = "CREATE_GRN", EventType = "INSERT", EntityType = "Grn", EntityId = newGrn.GrnId, UserId = newGrn.CreatedById,
                Notes = $"Quản lý {creator.FullName} tạo phiếu nhập nháp mới. Mã: {newGrn.GrnNumber}. Lý do: {newGrn.Notes}", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });
            await _context.SaveChangesAsync();

            return Ok(new { message = "Tạo phiếu nhập thành công!", grnId = newGrn.GrnId, grnNumber = newGrn.GrnNumber });
        }

        [HttpPost("{grnId}/Approve")]
        public async Task<IActionResult> ApproveGrn(int grnId, [FromQuery] int approvedById, [FromQuery] int assignedStaffId)
        {
            var grn = await _context.Grns.FindAsync(grnId);
            if (grn == null) return NotFound("Không tìm thấy Phiếu nhập!");

            var approver = await _context.Users.FindAsync(approvedById);
            if (approver == null || approver.Role.ToString() != "Manager") return BadRequest("Người duyệt phải là Quản lý!");

            var staff = await _context.Users.FindAsync(assignedStaffId);
            if (staff == null || staff.Role.ToString() != "Staff") return BadRequest("Nhân viên không hợp lệ!");

            if (grn.Status != "DRAFT") return BadRequest("Chỉ có thể duyệt phiếu Nháp.");
            if (grn.CreatedById == approvedById) return BadRequest("Vi phạm quy tắc 4 mắt! Người tạo và duyệt phải khác nhau.");

            grn.Status = "APPROVED";
            grn.ApprovedById = approvedById;
            grn.AssignedStaffId = assignedStaffId; 
            
            // 🔴 ĐÃ GẮN TÊN QUẢN LÝ
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "APPROVE_GRN", EventType = "UPDATE", EntityType = "Grn", EntityId = grn.GrnId, UserId = approvedById,
                Notes = $"Quản lý {approver.FullName} duyệt phiếu và phân công cho nhân viên: {staff.FullName}", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = "Duyệt và phân công thành công cho: " + staff.FullName });
        }

        [HttpGet("Staff/{staffId}")]
        public async Task<IActionResult> GetPendingGrnsByStaff(int staffId)
        {
            var grns = await _context.Grns.Include(g => g.GrnDetails).Where(g => (g.Status == "APPROVED" || g.Status == "IN_PROGRESS") && g.AssignedStaffId == staffId).OrderByDescending(g => g.CreatedDate).ToListAsync();
            return Ok(grns);
        }

        [HttpGet]
        public async Task<IActionResult> GetPendingGrns()
        {
            var grns = await _context.Grns.Include(g => g.GrnDetails)
                .Where(g => g.Status == "DRAFT" || g.Status == "APPROVED" || g.Status == "IN_PROGRESS")
                .OrderByDescending(g => g.CreatedDate).ToListAsync();
                
            return Ok(grns);
        }

        [HttpPost("{grnId}/ConfirmPutAway")]
        public async Task<IActionResult> ConfirmPutAway(
            int grnId, [FromQuery] int staffId, [FromQuery] string locationCode, 
            [FromQuery] string? lotNumber, [FromQuery] string? expiryDate,
            [FromQuery] int productId, [FromQuery] int actualQty,
            [FromQuery] string? reason = "")
        {
            var staff = await _context.Users.FindAsync(staffId);
            if (actualQty <= 0) return BadRequest("❌ LỖI: Số lượng cất hàng phải lớn hơn 0!");

            var grn = await _context.Grns.Include(g => g.GrnDetails).FirstOrDefaultAsync(g => g.GrnId == grnId);
            if (grn == null) return NotFound("Không tìm thấy Phiếu nhập!");
            if (grn.Status == "CANCELED" || grn.Status == "COMPLETED") return BadRequest($"❌ TỪ CHỐI: Phiếu đã {grn.Status}!");

            var location = await _context.Locations.FirstOrDefaultAsync(l => l.LocationCode == locationCode || l.Barcode == locationCode);
            if (location == null) return BadRequest($"Không tìm thấy Kệ {locationCode}!");
            if (location.IsFrozen) return BadRequest($"❌ LỖI: Kệ [{locationCode}] đang BỊ KHÓA!");

            var item = grn.GrnDetails.FirstOrDefault(i => i.ProductId == productId);
            if (item == null) return BadRequest("Sản phẩm này không có trong phiếu!");
            if (item.ExpectedQuantity <= 0) return BadRequest("❌ LỖI: Sản phẩm đã cất ĐỦ số lượng!");

            int excessQty = 0;
            string warningMessage = "";

            if (actualQty > item.ExpectedQuantity)
            {
                excessQty = actualQty - item.ExpectedQuantity;
                actualQty = item.ExpectedQuantity; 
                
                warningMessage = $"\n⚠️ HỆ THỐNG ĐÃ GHI NHẬN LÝ DO DƯ HÀNG: {reason}. Quản lý sẽ nhận được thông báo để xử lý {excessQty} sản phẩm dư.";
                grn.Notes += $"\n[BÁO CÁO DƯ HÀNG]: Sản phẩm ID {productId} dư {excessQty} cái. Lý do NV: {reason}";
            }
            else if (actualQty < item.ExpectedQuantity && !string.IsNullOrEmpty(reason))
            {
                grn.Notes += $"\n[BÁO CÁO THIẾU HÀNG]: Sản phẩm ID {productId} thiếu {item.ExpectedQuantity - actualQty} cái. Lý do NV: {reason}";
            }

            var currentTotalOnLocation = await _context.Inventories.Where(i => i.LocationId == location.LocationId).SumAsync(i => i.Quantity);
            if (currentTotalOnLocation + actualQty > location.MaxCapacity) return BadRequest($"LỖI: Kệ đã đầy!");

            if (string.IsNullOrEmpty(expiryDate) || !DateTime.TryParse(expiryDate, out DateTime parsedExpiryDate)) return BadRequest("LỖI: HSD không hợp lệ.");
            if (parsedExpiryDate.Date <= DateTime.UtcNow.Date) return BadRequest("LỖI: Hàng đã hết hạn!");

            string finalLotNumber = string.IsNullOrEmpty(lotNumber) ? "N/A" : lotNumber;
            var batch = await _context.Batches.FirstOrDefaultAsync(b => b.ProductId == productId && b.LotNumber == finalLotNumber && b.ExpiryDate == parsedExpiryDate);
            if (batch == null)
            {
                batch = new Batch { ProductId = productId, LotNumber = finalLotNumber, ManufactureDate = DateTime.UtcNow, ExpiryDate = parsedExpiryDate, Status = "ACTIVE" };
                _context.Batches.Add(batch);
                await _context.SaveChangesAsync(); 
            }

            var inventory = await _context.Inventories.FirstOrDefaultAsync(i => i.ProductId == productId && i.LocationId == location.LocationId && i.BatchId == batch.BatchId);
            if (inventory == null) _context.Inventories.Add(new Inventory { ProductId = productId, Quantity = actualQty, BatchId = batch.BatchId, LocationId = location.LocationId });
            else { inventory.Quantity += actualQty; inventory.LastUpdated = DateTime.UtcNow; }

            item.ExpectedQuantity -= actualQty;
            if (grn.Status == "APPROVED" || grn.Status == "DRAFT") grn.Status = "IN_PROGRESS"; 

            string logNote = $"Nhân viên {staff?.FullName ?? staffId.ToString()} cất {actualQty} SP lên kệ {location.LocationCode}.";
            if (excessQty > 0) logNote += $" [Phát sinh DƯ {excessQty} SP. Lý do: {reason}]";
            else if (!string.IsNullOrEmpty(reason)) logNote += $" [Phát sinh THIẾU. Lý do: {reason}]";

            _context.AuditLogs.Add(new AuditLog {
                EventCode = "PUTAWAY_GRN", EventType = "UPDATE", EntityType = "Inventory", EntityId = grn.GrnId, UserId = staffId,
                Notes = logNote, IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"✅ Đã cất thành công phần hợp lệ." + warningMessage });
        }

        [HttpGet("{grnId}/Details")]
        public async Task<IActionResult> GetGrnDetails(int grnId)
        {
            var grn = await _context.Grns.Include(g => g.GrnDetails).FirstOrDefaultAsync(g => g.GrnId == grnId);
            if (grn == null) return NotFound("Không tìm thấy phiếu!");
            var productIds = grn.GrnDetails.Select(d => d.ProductId).Distinct().ToList();
            var products = await _context.Products.Where(p => productIds.Contains(p.ProductId)).ToDictionaryAsync(p => p.ProductId);
            var result = new { grnId = grn.GrnId, status = grn.Status, createdDate = grn.CreatedDate, grnDetails = grn.GrnDetails.Select(d => new { productId = d.ProductId, productName = products.TryGetValue(d.ProductId, out var prod) ? prod.ProductName : "Unknown", unit = prod?.UnitOfMeasure, expectedQuantity = d.ExpectedQuantity }) };
            return Ok(result);
        }

        [HttpPut("{grnId}/UpdateItemQuantity")]
        public async Task<IActionResult> UpdateGrnItemQuantity(int grnId, [FromQuery] int managerId, [FromQuery] int productId, [FromQuery] int newQuantity)
        {
            var manager = await _context.Users.FindAsync(managerId);
            if (manager == null || manager.Role.ToString() != "Manager") return BadRequest("Chỉ Quản lý mới có quyền sửa phiếu!");

            var grn = await _context.Grns.Include(g => g.GrnDetails).FirstOrDefaultAsync(g => g.GrnId == grnId);
            if (grn == null) return NotFound("Không tìm thấy phiếu!");
            if (grn.Status == "COMPLETED" || grn.Status == "CANCELLED") return BadRequest("Không thể sửa phiếu đã chốt/hủy!");

            var item = grn.GrnDetails.FirstOrDefault(d => d.ProductId == productId);
            if (item == null) return BadRequest("Sản phẩm không có trong phiếu!");

            int oldQty = item.ExpectedQuantity;
            item.ExpectedQuantity = newQuantity; 
            
            // 🔴 ĐÃ GẮN TÊN QUẢN LÝ
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "UPDATE_GRN_QTY", EventType = "UPDATE", EntityType = "GrnDetail", EntityId = grn.GrnId, UserId = managerId,
                Notes = $"Quản lý {manager.FullName} sửa số lượng SP {productId} từ {oldQty} thành {newQuantity}.", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"Đã cập nhật số lượng thành công!" });
        }

        [HttpPut("CloseGrn/{grnId}")]
        public async Task<IActionResult> CloseGrnManual(int grnId, [FromQuery] int managerId)
        {
            var manager = await _context.Users.FindAsync(managerId);
            if (manager == null || manager.Role.ToString() != "Manager") return BadRequest("Chỉ Quản lý mới có quyền chốt phiếu!");

            var grn = await _context.Grns.FindAsync(grnId);
            if (grn == null) return NotFound("Không tìm thấy Phiếu nhập.");
            if (grn.Status == "COMPLETED") return BadRequest("Phiếu đã hoàn thành từ trước.");

            grn.Status = "COMPLETED"; 

            // 🔴 ĐÃ GẮN TÊN QUẢN LÝ
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "CLOSE_GRN", EventType = "UPDATE", EntityType = "Grn", EntityId = grn.GrnId, UserId = managerId,
                Notes = $"Quản lý {manager.FullName} xác nhận chốt sổ phiếu nhập.", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"Đã ép chốt Phiếu {grnId} thành công." });
        }

        [HttpPost("{grnId}/Reject")]
        public async Task<IActionResult> RejectGrn(int grnId, [FromQuery] int managerId, [FromQuery] string reason)
        {
            var manager = await _context.Users.FindAsync(managerId);
            if (manager == null || manager.Role.ToString() != "Manager") return BadRequest("Chỉ Quản lý mới có quyền Hủy phiếu!");
            
            if (string.IsNullOrWhiteSpace(reason)) return BadRequest("LỖI: Bắt buộc phải nhập lý do Hủy phiếu!");

            var grn = await _context.Grns.FindAsync(grnId);
            if (grn == null) return NotFound("Không tìm thấy Phiếu nhập.");
            
            if (grn.Status == "COMPLETED" || grn.Status == "CANCELED")
            {
                return BadRequest("Không thể hủy phiếu đã hoàn thành hoặc đã bị hủy từ trước.");
            }

            grn.Status = "CANCELED"; 
            
            // 🔴 ĐÃ GẮN TÊN QUẢN LÝ
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "REJECT_GRN", EventType = "DELETE", EntityType = "Grn", EntityId = grn.GrnId, UserId = managerId,
                Notes = $"Quản lý {manager.FullName} TỪ CHỐI DUYỆT và HỦY phiếu. Lý do: {reason}", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();

            return Ok(new { message = $"❌ Đã TỪ CHỐI và HỦY Phiếu {grnId}. Lý do: {reason}" });
        }
    }
}