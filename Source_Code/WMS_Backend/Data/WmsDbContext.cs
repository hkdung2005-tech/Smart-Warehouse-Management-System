using Microsoft.EntityFrameworkCore;
using WmsApi.Models;

namespace WmsApi.Data
{
    public class WmsDbContext : DbContext
    {
        public WmsDbContext(DbContextOptions<WmsDbContext> options) : base(options) { }

        public DbSet<Location> Locations { get; set; }
        public DbSet<Product> Products { get; set; }
        public DbSet<Grn> Grns { get; set; }
        public DbSet<GrnDetail> GrnDetails { get; set; }
        public DbSet<Batch> Batches { get; set; }
        public DbSet<Inventory> Inventories { get; set; }
        
        // 1. THÊM BẢNG USERS VÀO ĐÂY
        public DbSet<User> Users { get; set; } 

        public DbSet<Gin> Gins { get; set; }
        public DbSet<GinItem> GinItems { get; set; }

        public DbSet<StockCountCard> StockCountCards { get; set; }
        public DbSet<StockCountItem> StockCountItems { get; set; }

        public DbSet<AuditLog> AuditLogs { get; set; }

        // 2. TẠO DỮ LIỆU MỒI (SEED DATA)
       protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

            // 🔴 1. NGĂN CHẶN LỖI CASCADE CHO BẢNG KIỂM KÊ
            modelBuilder.Entity<StockCountItem>()
                .HasOne(s => s.Product).WithMany().HasForeignKey(s => s.ProductId).OnDelete(DeleteBehavior.NoAction);
            modelBuilder.Entity<StockCountItem>()
                .HasOne(s => s.Batch).WithMany().HasForeignKey(s => s.BatchId).OnDelete(DeleteBehavior.NoAction);
            modelBuilder.Entity<StockCountItem>()
                .HasOne(s => s.Location).WithMany().HasForeignKey(s => s.LocationId).OnDelete(DeleteBehavior.NoAction);

            // 🔴 2. NGĂN CHẶN LỖI CASCADE CHO BẢNG CHI TIẾT PHIẾU XUẤT (LỖI MỚI)
            modelBuilder.Entity<GinItem>()
                .HasOne(g => g.Product).WithMany().HasForeignKey(g => g.ProductId).OnDelete(DeleteBehavior.NoAction);
            modelBuilder.Entity<GinItem>()
                .HasOne(g => g.Batch).WithMany().HasForeignKey(g => g.BatchId).OnDelete(DeleteBehavior.NoAction);
            modelBuilder.Entity<GinItem>()
                .HasOne(g => g.Location).WithMany().HasForeignKey(g => g.LocationId).OnDelete(DeleteBehavior.NoAction);
        }
    }
}