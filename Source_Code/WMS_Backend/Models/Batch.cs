using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("batches")]
    public class Batch
    {
        [Key]
        public int BatchId { get; set; }

        public int ProductId { get; set; }
        [ForeignKey("ProductId")]
        public Product? Product { get; set; }

        [Required, MaxLength(100)]
        public string LotNumber { get; set; } = string.Empty;

        public DateTime ManufactureDate { get; set; }
        
        public DateTime ExpiryDate { get; set; }

        [MaxLength(200)]
        public string? Barcode { get; set; }

        [MaxLength(20)]
        public string Status { get; set; } = "ACTIVE"; // ACTIVE, QUARANTINED, EXPIRED

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}