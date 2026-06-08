namespace WmsApi.Models
{
    public class Grn
    {
        public int GrnId { get; set; }
        public string GrnCode { get; set; } = string.Empty;
        public string Status { get; set; } = "DRAFT"; 
        public int CreatedById { get; set; } 
        public int? ApprovedById { get; set; } 
        
        // THÊM DÒNG NÀY: ID của nhân viên kho được giao việc
        public int? AssignedStaffId { get; set; } 
        
        public DateTime CreatedDate { get; set; } = DateTime.UtcNow;
        public List<GrnDetail> GrnDetails { get; set; } = new List<GrnDetail>();

        // Thêm 2 dòng này vào
        public string? GrnNumber { get; set; }
        public string? Notes { get; set; }
    }

    public class GrnDetail
    {
        public int GrnDetailId { get; set; }
        public int GrnId { get; set; }
        public int ProductId { get; set; }
        public int ExpectedQuantity { get; set; } 
    }
}