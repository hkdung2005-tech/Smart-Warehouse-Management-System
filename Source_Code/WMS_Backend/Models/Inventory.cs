using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("inventory")]
    public class Inventory
    {
        [Key]
        public int InventoryId { get; set; }

        // BỔ SUNG DÒNG NÀY (Để Controller có thể nhận diện và cộng số lượng theo Sản phẩm)
        public int ProductId { get; set; }

        public int LocationId { get; set; }
        [ForeignKey("LocationId")]
        public Location? Location { get; set; }

        public int BatchId { get; set; }
        [ForeignKey("BatchId")]
        public Batch? Batch { get; set; }

        public int Quantity { get; set; } // Available Qty
        
        public int ReservedQty { get; set; } = 0; // Đặt chỗ cho phiếu xuất
        
        public DateTime LastUpdated { get; set; } = DateTime.UtcNow;

        
    }
}