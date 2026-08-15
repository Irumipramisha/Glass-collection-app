using System;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace GlassCollectionAPI.Models;

public class Collection
{
    [Key]
    [DatabaseGenerated(DatabaseGeneratedOption.Identity)]
    public int Id { get; set; }

    public string SupplierId { get; set; } = string.Empty; // FIX 1: string -> int

    [Column(TypeName = "decimal(18,2)")]
    public decimal ClearGlassKg { get; set; } // FIX 2: double -> decimal

    [Column(TypeName = "decimal(18,2)")]
    public decimal ColouredGlassKg { get; set; } // FIX 2: double -> decimal

    [Column(TypeName = "decimal(18,2)")]
    public decimal CollectedKg { get; set; } // FIX 2: double -> decimal

    public string Condition { get; set; } = "Good";
    [Column(TypeName = "timestamp with time zone")]
public DateTime CollectionDate { get; set; } = DateTime.UtcNow;
    public string SessionId { get; set; } = string.Empty;
    public string Barcode { get; set; } = string.Empty;
}