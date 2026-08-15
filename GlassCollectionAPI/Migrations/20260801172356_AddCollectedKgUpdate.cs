using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace GlassCollectionAPI.Migrations
{
    /// <inheritdoc />
    public partial class AddCollectedKgUpdate : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<double>(
                name: "CollectedKg",
                table: "Collections",
                type: "double precision",
                nullable: false,
                defaultValue: 0.0);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "CollectedKg",
                table: "Collections");
        }
    }
}
