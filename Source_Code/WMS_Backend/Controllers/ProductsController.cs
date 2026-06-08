using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class ProductsController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public ProductsController(WmsDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<Product>>> GetProducts()
        {
            return await _context.Products.ToListAsync();
        }

        [HttpPost]
        public async Task<ActionResult<Product>> PostProduct([FromQuery] int adminId, [FromBody] Product product)
        {
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ Admin mới được phép tạo sản phẩm mới.");

            bool isDuplicate = await _context.Products.AnyAsync(p => p.SkuCode == product.SkuCode || p.Barcode == product.Barcode);
            if (isDuplicate) return BadRequest($"❌ TỪ CHỐI TẠO: Mã SKU '{product.SkuCode}' hoặc Barcode '{product.Barcode}' đã tồn tại!");

            _context.Products.Add(product);
            await _context.SaveChangesAsync(); 

            _context.AuditLogs.Add(new AuditLog {
                EventCode = "CREATE_PRODUCT", EventType = "INSERT", EntityType = "Product", EntityId = product.ProductId, UserId = adminId,
                Notes = $"Tạo sản phẩm mới: {product.ProductName} (SKU: {product.SkuCode}).", IsManualEntry = true, Timestamp = DateTime.UtcNow
            });
            await _context.SaveChangesAsync();

            return CreatedAtAction(nameof(GetProducts), new { id = product.ProductId }, product);
        }

        // =========================================================
        // 🔴 API MỚI: QUẢN LÝ BẬT / TẮT TRẠNG THÁI SẢN PHẨM
        // =========================================================
        [HttpPut("{productId}/UpdateStatus")]
        public async Task<IActionResult> UpdateProductStatus(int productId, [FromQuery] int adminId, [FromQuery] bool isActive)
        {
            var admin = await _context.Users.FindAsync(adminId);
            if (admin == null || admin.Role.ToString() != "Admin")
                return BadRequest("❌ LỖI PHÂN QUYỀN: Chỉ Admin mới có quyền khóa/mở sản phẩm.");

            var product = await _context.Products.FindAsync(productId);
            if (product == null) return NotFound("Không tìm thấy sản phẩm.");

            bool oldStatus = product.IsActive;
            if (oldStatus == isActive) return BadRequest("Trạng thái này đã được thiết lập từ trước.");

            product.IsActive = isActive; // Đổi trạng thái

            // Ghi Audit Log
            _context.AuditLogs.Add(new AuditLog {
                EventCode = "UPDATE_PRODUCT_STATUS", EventType = "UPDATE", EntityType = "Product", EntityId = product.ProductId, UserId = adminId,
                Notes = $"Đổi trạng thái SP '{product.ProductName}' từ {(oldStatus ? "HOẠT ĐỘNG" : "NGƯNG")} sang {(isActive ? "HOẠT ĐỘNG" : "NGƯNG")}.", 
                IsManualEntry = true, Timestamp = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
            return Ok(new { message = $"✅ Đã {(isActive ? "MỞ KHÓA" : "ĐÓNG BĂNG")} sản phẩm '{product.ProductName}' thành công!" });
        }
    }
}