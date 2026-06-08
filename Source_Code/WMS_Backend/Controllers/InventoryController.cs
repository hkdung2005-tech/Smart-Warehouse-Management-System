using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    // Class hứng dữ liệu từ App gửi lên
    public class PutAwayRequest
    {
        public int ProductId { get; set; }
        public string LocationCode { get; set; } = string.Empty;
        public string LotNumber { get; set; } = string.Empty;
        public DateTime ExpiryDate { get; set; }
        public int Quantity { get; set; }
    }

    [Route("api/[controller]")]
    [ApiController]
    public class InventoryController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public InventoryController(WmsDbContext context)
        {
            _context = context;
        }

        [HttpPost("PutAway")]
        public async Task<IActionResult> PutAway([FromBody] PutAwayRequest req)
        {
            // 1. Kiểm tra Kệ hàng có tồn tại không
            var location = await _context.Locations.FirstOrDefaultAsync(l => l.Barcode == req.LocationCode || l.LocationCode == req.LocationCode);
            if (location == null) return BadRequest("Không tìm thấy Kệ hàng này!");

            // 2. Tìm Lô hàng (Batch), nếu chưa có thì tạo mới
            var batch = await _context.Batches.FirstOrDefaultAsync(b => b.ProductId == req.ProductId && b.LotNumber == req.LotNumber);
            if (batch == null)
            {
                batch = new Batch
                {
                    ProductId = req.ProductId,
                    LotNumber = req.LotNumber,
                    ManufactureDate = DateTime.UtcNow,
                    ExpiryDate = req.ExpiryDate,
                    Status = "ACTIVE"
                };
                _context.Batches.Add(batch);
                await _context.SaveChangesAsync(); // Lưu để lấy ID của Batch mới
            }

            // 3. Cập nhật Tồn kho (Inventory)
            var inventory = await _context.Inventories.FirstOrDefaultAsync(i => i.LocationId == location.LocationId && i.BatchId == batch.BatchId);
            if (inventory == null)
            {
                inventory = new Inventory
                {
                    ProductId = req.ProductId,
                    LocationId = location.LocationId,
                    BatchId = batch.BatchId,
                    Quantity = req.Quantity
                };
                _context.Inventories.Add(inventory);
            }
            else
            {
                inventory.Quantity += req.Quantity; // Nếu đã có hàng ở kệ này thì cộng dồn
                inventory.LastUpdated = DateTime.UtcNow;
            }

            await _context.SaveChangesAsync();
            return Ok(new { message = "✅ Nhập kho thành công!" });
        }

        // GET: api/Inventory
        // API dùng để xem toàn bộ hàng đang có trong kho
        [HttpGet]
        public async Task<IActionResult> GetInventory()
        {
            // Kết hợp 4 bảng: Tồn kho, Kệ hàng, Lô hàng và Sản phẩm để hiển thị cho đẹp
            var inventoryList = await (from inv in _context.Inventories
                                       join loc in _context.Locations on inv.LocationId equals loc.LocationId
                                       join batch in _context.Batches on inv.BatchId equals batch.BatchId
                                       join prod in _context.Products on batch.ProductId equals prod.ProductId
                                       select new
                                       {
                                           InventoryId = inv.InventoryId,
                                           LocationCode = loc.LocationCode,
                                           ProductName = prod.ProductName,
                                           LotNumber = batch.LotNumber,
                                           Quantity = inv.Quantity,
                                           ExpiryDate = batch.ExpiryDate,
                                           LastUpdated = inv.LastUpdated
                                       }).ToListAsync();

            return Ok(inventoryList);
        }
        // =======================================================
        // API ĐỐI CHIẾU THUẬT TOÁN FEFO (DÀNH CHO BÁO CÁO DEMO)
        // =======================================================
        [HttpGet("FEFO-View")]
        public async Task<IActionResult> GetFEFOView()
        {
            var inventory = await _context.Inventories
    .Join(_context.Products, inv => inv.ProductId, p => p.ProductId, (inv, p) => new { inv, p })
    .Join(_context.Batches, temp => temp.inv.BatchId, b => b.BatchId, (temp, b) => new { temp.inv, temp.p, b })
    .Join(_context.Locations, temp2 => temp2.inv.LocationId, l => l.LocationId, (temp2, l) => new { temp2.inv, temp2.p, temp2.b, l })
    .Where(x => x.inv.Quantity > 0)
    .OrderBy(x => x.b.ExpiryDate)
    .Select(x => new {
        x.p.ProductName,
        x.l.LocationCode,
        x.b.LotNumber,
        x.inv.Quantity,
        x.b.ExpiryDate,
        DaysToExpiry = (x.b.ExpiryDate - DateTime.UtcNow).Days
    })
    .ToListAsync();

            return Ok(inventory);
        }
        
    }
}