using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class DashboardController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public DashboardController(WmsDbContext context)
        {
            _context = context;
        }

        [HttpGet("Manager")]
        public async Task<IActionResult> GetManagerDashboard()
        {
            // 1. Tổng quan tồn kho
            var totalStock = await _context.Inventories.SumAsync(i => i.Quantity);
            var totalProducts = await _context.Products.CountAsync();

            // 2. Số lượng phiếu đang treo (Chưa hoàn tất/hủy)
            var pendingGrns = await _context.Grns.CountAsync(g => g.Status != "COMPLETED" && g.Status != "CANCELED");
            var pendingGins = await _context.Gins.CountAsync(g => g.Status != "COMPLETED" && g.Status != "CANCELED");
            var activeSccs = await _context.StockCountCards.CountAsync(s => s.Status == "IN_PROGRESS" || s.Status == "REVIEW_REQUIRED");

            // 3. Cảnh báo hàng sắp hết (Tồn kho < 20 cái, bao gồm cả hàng chưa từng nhập kho)
            var lowStockItems = await _context.Products
                .Select(p => new {
                    ProductName = p.ProductName,
                    // Tính tổng tồn kho của sản phẩm này. Nếu không có dòng nào trong Inventories thì trả về 0
                    TotalQuantity = _context.Inventories
                                        .Where(i => i.ProductId == p.ProductId)
                                        .Sum(i => (int?)i.Quantity) ?? 0
                })
                .Where(x => x.TotalQuantity < 20) // Ngưỡng an toàn là 20
                .OrderBy(x => x.TotalQuantity)    // Ưu tiên hiển thị mấy món 0 cái lên đầu
                .Take(5) 
                .ToListAsync();

            return Ok(new
            {
                totalStock,
                totalProducts,
                pendingGrns,
                pendingGins,
                activeSccs,
                lowStockItems
            });
        }
    }
}