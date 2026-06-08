using System.Text.Json.Serialization; // Thêm dòng này

namespace WmsApi.Models
{
    [JsonConverter(typeof(JsonStringEnumConverter))] // Thêm dòng này
    public enum UserRole
    {
        Manager,
        Staff,

        Admin
    }

    public class User
    {
        public int UserId { get; set; }
        public string Username { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
        
        public UserRole Role { get; set; } = UserRole.Staff; 
        
        public string FullName { get; set; } = string.Empty;
        public bool IsActive { get; set; } = true;
    }
}