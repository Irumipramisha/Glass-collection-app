using Microsoft.EntityFrameworkCore;
using GlassCollectionAPI.Models;

namespace GlassCollectionAPI.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options)
        : base(options)
    {
    }

    public DbSet<Supplier> Suppliers { get; set; }
    public DbSet<Collection> Collections { get; set; }
    public DbSet<Trip> Trips { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // Seed data with BarcodeReference included
        modelBuilder.Entity<Supplier>().HasData(
            new Supplier
            {
                Id = 1,
                SupplierId = "SUP001",
                Name = "Supplier A",
                BarcodeReference = "BC-001",
                Latitude = 6.9271,
                Longitude = 79.8612,
                ExpectedKg = 100,
                Status = "Active",
                ClearGlassKg = 0.0,
                ColouredGlassKg = 0.0
            },
            new Supplier
            {
                Id = 2,
                SupplierId = "SUP002",
                Name = "Supplier B",
                BarcodeReference = "BC-002",
                Latitude = 6.9300,
                Longitude = 79.8700,
                ExpectedKg = 150,
                Status = "Active",
                ClearGlassKg = 0.0,
                ColouredGlassKg = 0.0
            },
            new Supplier
            {
                Id = 3,
                SupplierId = "SUP003",
                Name = "Supplier C",
                BarcodeReference = "BC-003",
                Latitude = 6.9400,
                Longitude = 79.8800,
                ExpectedKg = 200,
                Status = "Active",
                ClearGlassKg = 0.0,
                ColouredGlassKg = 0.0
            },
            new Supplier
            {
                Id = 4,
                SupplierId = "SUP004",
                Name = "Supplier D",
                BarcodeReference = "BC-004",
                Latitude = 6.9500,
                Longitude = 79.8900,
                ExpectedKg = 120,
                Status = "Active",
                ClearGlassKg = 0.0,
                ColouredGlassKg = 0.0
            },
            new Supplier
            {
                Id = 5,
                SupplierId = "SUP005",
                Name = "Supplier E",
                BarcodeReference = "BC-005",
                Latitude = 6.9600,
                Longitude = 79.9000,
                ExpectedKg = 80,
                Status = "Active",
                ClearGlassKg = 0.0,
                ColouredGlassKg = 0.0
            }
        );
    }
}