using Microsoft.AspNetCore.Mvc;
using GlassCollectionAPI.Data;
using GlassCollectionAPI.Models;
using Microsoft.EntityFrameworkCore;

namespace GlassCollectionAPI.Controllers;

[ApiController]
[Route("api/[controller]")]
public class CollectionsController : ControllerBase
{
    private readonly AppDbContext _context;

    public CollectionsController(AppDbContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<Collection>>> GetCollections()
    {
        return Ok(await _context.Collections.ToListAsync());
    }

    [HttpGet("{id}")]
    public async Task<ActionResult<Collection>> GetCollection(int id)
    {
        var collection = await _context.Collections.FindAsync(id);
        if (collection == null) return NotFound();
        return Ok(collection);
    }

    [HttpPost]
    public async Task<IActionResult> SubmitCollection([FromBody] Collection collection)
    {
        return await HandleSingleCollection(collection);
    }


    [HttpPost("sync")]
    public async Task<IActionResult> SyncCollections([FromBody] List<Collection> collections)
    {
        if (collections == null ||!collections.Any())
            return BadRequest("No collections to sync.");

        using var transaction = await _context.Database.BeginTransactionAsync();
        try
        {
            foreach (var collection in collections)
            {
                var result = await HandleSingleCollection(collection, saveChanges: false);
                if (result is BadRequestObjectResult || result is NotFoundObjectResult)
                    throw new Exception("Validation failed for one of the records");
            }

            await _context.SaveChangesAsync();
            await transaction.CommitAsync();

            return Ok(new { success = true, syncedCount = collections.Count });
        }
        catch (Exception ex)
        {
            await transaction.RollbackAsync();
            return StatusCode(500, new { message = "Sync failed", error = ex.Message });
        }
    }
    // =================================

    
    private async Task<IActionResult> HandleSingleCollection(Collection collection, bool saveChanges = true)
    {
        if (collection == null)
            return BadRequest("Collection data is missing.");

        var supplier = await _context.Suppliers
        .FirstOrDefaultAsync(s => s.SupplierId == collection.SupplierId);

        if (supplier == null)
            return NotFound($"Supplier with ID {collection.SupplierId} not found.");

        collection.CollectionDate = DateTime.UtcNow;
        _context.Collections.Add(collection);

        supplier.ClearGlassKg += (double)collection.ClearGlassKg;
        supplier.ColouredGlassKg += (double)collection.ColouredGlassKg;
        supplier.Status = "Completed";
        _context.Suppliers.Update(supplier);

        if (saveChanges)
        {
            await _context.SaveChangesAsync();
            decimal totalClearKg = (decimal)supplier.ClearGlassKg;
            decimal totalColorKg = (decimal)supplier.ColouredGlassKg;
            decimal totalKg = totalClearKg + totalColorKg;

            return Ok(new
            {
                success = true,
                message = "Collection saved and supplier totals updated.",
                totalClearKg = totalClearKg,
                totalColorKg = totalColorKg,
                totalKg = totalKg,
                supplier = new
                {
                    supplier.SupplierId,
                    supplier.Name,
                    supplier.Status,
                    supplier.ClearGlassKg,
                    supplier.ColouredGlassKg,
                    TotalCollected = totalKg
                }
            });
        }
        return Ok();
    }
}