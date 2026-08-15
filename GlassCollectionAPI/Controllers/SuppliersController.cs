using Microsoft.AspNetCore.Mvc;
using GlassCollectionAPI.Data;
using GlassCollectionAPI.Models;
using GlassCollectionAPI.DTOs;
using Microsoft.EntityFrameworkCore;

namespace GlassCollectionAPI.Controllers;

[ApiController]
[Route("api/[controller]")]
public class SuppliersController : ControllerBase
{
    private readonly AppDbContext _context;

    public SuppliersController(AppDbContext context)
    {
        _context = context;
    }

    // GET: api/suppliers
    [HttpGet]
    [ProducesResponseType(StatusCodes.Status200OK, Type = typeof(IEnumerable<SupplierDto>))]
    public async Task<ActionResult<IEnumerable<SupplierDto>>> GetSuppliers()
    {
        var suppliers = await _context.Suppliers
            .Select(s => new SupplierDto
            {
                SupplierId = s.SupplierId,
                Name = s.Name,
                Status = s.Status ?? "Pending",
                Latitude = s.Latitude,
                Longitude = s.Longitude,
                ExpectedKg = s.ExpectedKg,
                // New fields – included
                ClearGlassKg = s.ClearGlassKg,
                ColouredGlassKg = s.ColouredGlassKg
            })
            .ToListAsync();

        return Ok(suppliers);
    }

    // GET: api/suppliers/S001
    [HttpGet("{id}")]
    [ProducesResponseType(StatusCodes.Status200OK, Type = typeof(SupplierDto))]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<SupplierDto>> GetSupplier(string id)
    {
        var supplier = await _context.Suppliers
            .Where(s => s.SupplierId == id || s.Id.ToString() == id)
            .Select(s => new SupplierDto
            {
                SupplierId = s.SupplierId,
                Name = s.Name,
                Status = s.Status ?? "Pending",
                Latitude = s.Latitude,
                Longitude = s.Longitude,
                ExpectedKg = s.ExpectedKg,
                // New fields – included
                ClearGlassKg = s.ClearGlassKg,
                ColouredGlassKg = s.ColouredGlassKg
            })
            .FirstOrDefaultAsync();

        if (supplier == null)
        {
            return NotFound();
        }

        return Ok(supplier);
    }

    // POST: api/suppliers
    [HttpPost]
    [ProducesResponseType(StatusCodes.Status201Created, Type = typeof(Supplier))]
    public async Task<ActionResult<Supplier>> PostSupplier(Supplier supplier)
    {
        if (string.IsNullOrWhiteSpace(supplier.Status))
        {
            supplier.Status = "Pending";
        }

        // If the new fields are not provided, default to 0 (optional)
        // They will be 0 by default anyway.

        _context.Suppliers.Add(supplier);
        await _context.SaveChangesAsync();

        return CreatedAtAction(
            nameof(GetSupplier),
            new { id = supplier.Id },
            supplier);
    }
}