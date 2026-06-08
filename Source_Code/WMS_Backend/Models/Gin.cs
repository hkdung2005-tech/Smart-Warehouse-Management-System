using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("gin")]
    public class Gin
    {
        [Key]
        public int GinId { get; set; }

        [Required, MaxLength(50)]
        public string GinNumber { get; set; } = string.Empty;

        [MaxLength(200)]
        public string? Barcode { get; set; }

        [MaxLength(100)]
        public string? Reason { get; set; }

        [MaxLength(20)]
        public string Status { get; set; } = "DRAFT";

        public int? CreatedBy { get; set; }
        [ForeignKey("CreatedBy")]
        public User? Creator { get; set; }

        public int? ApprovedBy { get; set; }
        [ForeignKey("ApprovedBy")]
        public User? Approver { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? ApprovedAt { get; set; }
        public DateTime? CompletedAt { get; set; }
        public string? Notes { get; set; }
    }
}