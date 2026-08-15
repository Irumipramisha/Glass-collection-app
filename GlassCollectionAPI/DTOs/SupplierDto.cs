namespace GlassCollectionAPI.DTOs;

public class SupplierDto
{
    public string SupplierId { get; set; } = string.Empty;
    public string Name { get; set; }
    public string BarcodeReference { get; set; } 
    public string Status { get; set; }
    public double Latitude { get; set; }
    public double Longitude { get; set; }
    public double ExpectedKg { get; set; }
    public double ClearGlassKg { get; set; }
    public double ColouredGlassKg { get; set; }
}