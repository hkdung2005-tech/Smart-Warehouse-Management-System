using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WmsApi.Models
{
    [Table("locations")]
    public class Location
    {
        [Key]
        public int LocationId { get; set; }

        [Required, MaxLength(20)]
        public string LocationCode { get; set; } = string.Empty;

        [MaxLength(10)]
        public string? Zone { get; set; }
        
        [MaxLength(10)]
        public string? Aisle { get; set; }
        
        [MaxLength(10)]
        public string? Col { get; set; }
        
        [MaxLength(10)]
        public string? Level { get; set; }

        [MaxLength(100)]
        public string? Barcode { get; set; }

        public int MaxCapacity { get; set; }
        
        public bool IsActive { get; set; } = true;

        public bool IsFrozen { get; set; } = false;
    }
}