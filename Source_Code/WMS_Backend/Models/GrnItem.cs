using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("grn_items")]
    public class GrnItem
    {
        [Key]
        public int GrnItemId { get; set; }

        public int GrnId { get; set; }
        [ForeignKey("GrnId")]
        public Grn? Grn { get; set; }

        public int ProductId { get; set; }
        [ForeignKey("ProductId")]
        public Product? Product { get; set; }

        public int? BatchId { get; set; }
        [ForeignKey("BatchId")]
        public Batch? Batch { get; set; }

        public int? LocationId { get; set; }
        [ForeignKey("LocationId")]
        public Location? Location { get; set; }

        public int ExpectedQty { get; set; }
        public int ReceivedQty { get; set; } = 0;

        [MaxLength(20)]
        public string Status { get; set; } = "PENDING"; // PENDING, RECEIVED, PARTIAL, OVER
    }
}