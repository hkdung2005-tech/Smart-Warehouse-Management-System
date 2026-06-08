using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("audit_logs")]
    public class AuditLog
    {
        [Key]
        public long LogId { get; set; }

        [MaxLength(50)]
        public string? EventCode { get; set; }

        [MaxLength(50)]
        public string? EventType { get; set; }

        [MaxLength(50)]
        public string? EntityType { get; set; }

        public int? EntityId { get; set; }

        public int? UserId { get; set; }
        [ForeignKey("UserId")]
        public User? User { get; set; }

        public DateTime Timestamp { get; set; } = DateTime.UtcNow;

        public string? OldValue { get; set; } // Lưu chuỗi JSON
        public string? NewValue { get; set; } // Lưu chuỗi JSON

        public bool IsManualEntry { get; set; }
        public string? Notes { get; set; }
    }
}