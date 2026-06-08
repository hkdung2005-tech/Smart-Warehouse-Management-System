using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WmsApi.Data;
using WmsApi.Models;

namespace WmsApi.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class BatchesController : ControllerBase
    {
        private readonly WmsDbContext _context;

        public BatchesController(WmsDbContext context)
        {
            _context = context;
        }

        // DÀNH CHO QUẢN LÝ: XEM TẤT CẢ LÔ HÀNG VÀ TÌNH TRẠNG HẠN SỬ DỤNG
        [HttpGet("Status")]
        public async Task<IActionResult> GetBatchesStatus()
        {
            var batches = await _context.Batches
                .Include(b => b.Product)
                .Select(b => new 
                {
                    b.BatchId,
                    b.LotNumber,
                    ProductId = b.ProductId,
                    ProductName = b.Product != null ? b.Product.ProductName : "N/A",
                    ExpiryDate = b.ExpiryDate,
                    // Tự động tính số ngày còn lại
                    DaysLeft = (b.ExpiryDate - DateTime.UtcNow).Days,
                    // Nếu ngày hết hạn nhỏ hơn hôm nay -> Trả về TRUE (Đã hết hạn)
                    IsExpired = b.ExpiryDate < DateTime.UtcNow 
                })
                .OrderBy(b => b.ExpiryDate) // Lô nào sắp hết hạn xếp lên đầu (Chuẩn bị cho FEFO)
                .ToListAsync();

            return Ok(batches);
        }
    }
}