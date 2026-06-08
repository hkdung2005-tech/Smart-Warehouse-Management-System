using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("gin_items")]
    public class GinItem
    {
        [Key]
        public int GinItemId { get; set; }

        public int GinId { get; set; }
        [ForeignKey("GinId")]
        public Gin? Gin { get; set; }

        public int ProductId { get; set; }
        [ForeignKey("ProductId")]
        public Product? Product { get; set; }

        public int BatchId { get; set; }
        [ForeignKey("BatchId")]
        public Batch? Batch { get; set; }

        public int LocationId { get; set; }
        [ForeignKey("LocationId")]
        public Location? Location { get; set; }

        public int RequestedQty { get; set; }
        public int PickedQty { get; set; } = 0;
        public int SortOrder { get; set; }

        [MaxLength(20)]
        public string Status { get; set; } = "PENDING";
    }
}