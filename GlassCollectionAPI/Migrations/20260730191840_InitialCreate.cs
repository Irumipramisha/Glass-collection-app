using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace GlassCollectionAPI.Migrations
{
    /// <inheritdoc />
    public partial class InitialCreate : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "Collections",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    SupplierId = table.Column<string>(type: "text", nullable: false),
                    ClearGlassKg = table.Column<double>(type: "double precision", nullable: false),
                    ColouredGlassKg = table.Column<double>(type: "double precision", nullable: false),
                    Condition = table.Column<string>(type: "text", nullable: false),
                    CollectionDate = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Collections", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Suppliers",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    SupplierId = table.Column<string>(type: "text", nullable: false),
                    Name = table.Column<string>(type: "text", nullable: false),
                    BarcodeReference = table.Column<string>(type: "text", nullable: false),
                    Status = table.Column<string>(type: "text", nullable: false),
                    Latitude = table.Column<double>(type: "double precision", nullable: false),
                    Longitude = table.Column<double>(type: "double precision", nullable: false),
                    ExpectedKg = table.Column<double>(type: "double precision", nullable: false),
                    ClearGlassKg = table.Column<double>(type: "double precision", nullable: false),
                    ColouredGlassKg = table.Column<double>(type: "double precision", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Suppliers", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "Trips",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    TotalDistance = table.Column<double>(type: "double precision", nullable: false),
                    Duration = table.Column<double>(type: "double precision", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Trips", x => x.Id);
                });

            migrationBuilder.InsertData(
                table: "Suppliers",
                columns: new[] { "Id", "BarcodeReference", "ClearGlassKg", "ColouredGlassKg", "ExpectedKg", "Latitude", "Longitude", "Name", "Status", "SupplierId" },
                values: new object[,]
                {
                    { 1, "BC-001", 0.0, 0.0, 100.0, 6.9271000000000003, 79.861199999999997, "Supplier A", "Active", "SUP001" },
                    { 2, "BC-002", 0.0, 0.0, 150.0, 6.9299999999999997, 79.870000000000005, "Supplier B", "Active", "SUP002" },
                    { 3, "BC-003", 0.0, 0.0, 200.0, 6.9400000000000004, 79.879999999999995, "Supplier C", "Active", "SUP003" },
                    { 4, "BC-004", 0.0, 0.0, 120.0, 6.9500000000000002, 79.890000000000001, "Supplier D", "Active", "SUP004" },
                    { 5, "BC-005", 0.0, 0.0, 80.0, 6.96, 79.900000000000006, "Supplier E", "Active", "SUP005" }
                });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "Collections");

            migrationBuilder.DropTable(
                name: "Suppliers");

            migrationBuilder.DropTable(
                name: "Trips");
        }
    }
}
