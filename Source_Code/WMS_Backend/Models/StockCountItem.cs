using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    public class StockCountItem
    {
        [Key]
        public int SccItemId { get; set; }
        public int SccId { get; set; }
        public int LocationId { get; set; }
        public int ProductId { get; set; }
        public int BatchId { get; set; }
        
        public int SystemQty { get; set; } // Số tồn kho máy tính
        public int CountedQty { get; set; } // Số nhân viên đếm được
        public int Variance { get; set; } // Độ lệch (Thừa/Thiếu)
        public string Status { get; set; } = "PENDING";

        // Liên kết khóa ngoại (Foreign Keys)
        [ForeignKey("SccId")]
        public StockCountCard? StockCountCard { get; set; }
        
        [ForeignKey("LocationId")]
        public Location? Location { get; set; }
        
        [ForeignKey("ProductId")]
        public Product? Product { get; set; }
        
        [ForeignKey("BatchId")]
        public Batch? Batch { get; set; }
    }
}