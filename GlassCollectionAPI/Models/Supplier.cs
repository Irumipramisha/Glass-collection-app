namespace GlassCollectionAPI.Models;

public class Supplier
{
    public int Id { get; set; }
    public string SupplierId { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string BarcodeReference { get; set; } = string.Empty;
    public string Status { get; set; } = "Pending";
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public double ExpectedKg { get; set; }
    public double ClearGlassKg { get; set; }
    public double ColouredGlassKg { get; set; }
}