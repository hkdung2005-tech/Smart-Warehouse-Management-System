using System.ComponentModel.DataAnnotations;

namespace WmsApi.Models
{
    public class StockCountCard
    {
        [Key]
        public int SccId { get; set; }
        public string SccNumber { get; set; } = string.Empty; // VD: SCC-20260529
        public string Status { get; set; } = "PENDING"; // PENDING, IN_PROGRESS, COMPLETED
        public int CreatedBy { get; set; }
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
        public DateTime? CompletedAt { get; set; }
    }
}