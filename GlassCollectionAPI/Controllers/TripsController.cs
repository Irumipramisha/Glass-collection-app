using Microsoft.AspNetCore.Mvc;
using GlassCollectionAPI.Data;
using GlassCollectionAPI.Models;
using GlassCollectionAPI.DTOs;
using Microsoft.EntityFrameworkCore;

namespace GlassCollectionAPI.Controllers;

[ApiController]
[Route("api/[controller]")]
public class TripsController : ControllerBase
{
    private readonly AppDbContext _context;

    public TripsController(AppDbContext context)
    {
        _context = context;
    }


    [HttpGet("today")]
    public async Task<ActionResult<object>> GetTodayTrip()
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
                ClearGlassKg = s.ClearGlassKg,
                ColouredGlassKg = s.ColouredGlassKg
            })
            .ToListAsync();


        double totalDistance = 0;


        // Calculate full route distance
        for (int i = 0; i < suppliers.Count - 1; i++)
        {
            totalDistance += CalculateDistance(
                suppliers[i].Latitude,
                suppliers[i].Longitude,
                suppliers[i + 1].Latitude,
                suppliers[i + 1].Longitude
            );
        }


        // Pending suppliers only
        var pendingSuppliers = suppliers
            .Where(s => s.Status != "Completed")
            .ToList();


        double remainingDistance = 0;


        // Calculate remaining distance
        for (int i = 0; i < pendingSuppliers.Count - 1; i++)
        {
            remainingDistance += CalculateDistance(
                pendingSuppliers[i].Latitude,
                pendingSuppliers[i].Longitude,
                pendingSuppliers[i + 1].Latitude,
                pendingSuppliers[i + 1].Longitude
            );
        }



        var tripData = new
        {
            Id = 1,

            // Full route distance
            TotalDistance = Math.Round(totalDistance, 2),

            // Remaining route distance
            RemainingDistance = Math.Round(remainingDistance, 2),

            RemainingStops = pendingSuppliers.Count,

            Stops = suppliers
        };


        return Ok(tripData);
    }



    [HttpGet("/api/route")]
    public async Task<IActionResult> GetRoute()
    {
        var sortedSuppliers = await _context.Suppliers
            .OrderBy(s => s.Latitude)
            .ToListAsync();

        return Ok(sortedSuppliers);
    }



    [HttpGet("/api/report")]
public async Task<ActionResult> GetReport()
{
    var collections = await _context.Collections
        .ToListAsync();


    // Total Weight Collected
    double totalWeight = collections.Sum(c =>
        (double)c.ClearGlassKg +
        (double)c.ColouredGlassKg
    );


    // Completed suppliers route distance
    var completedSuppliers = await _context.Suppliers
        .Where(s => s.Status == "Completed")
        .ToListAsync();


    double totalDistance = 0;


    for(int i = 0; i < completedSuppliers.Count - 1; i++)
    {
        totalDistance += CalculateDistance(
            completedSuppliers[i].Latitude,
            completedSuppliers[i].Longitude,
            completedSuppliers[i + 1].Latitude,
            completedSuppliers[i + 1].Longitude
        );
    }



    // Trip Duration
    var firstCollection = collections
        .OrderBy(c => c.CollectionDate)
        .FirstOrDefault();


    var lastCollection = collections
        .OrderByDescending(c => c.CollectionDate)
        .FirstOrDefault();



    double durationMinutes = 0;


    if(firstCollection != null && lastCollection != null)
    {
        durationMinutes =
            (lastCollection.CollectionDate -
            firstCollection.CollectionDate)
            .TotalMinutes;
    }



    return Ok(new
    {
        totalWeightCollected = 
            Math.Round(totalWeight,2),


        totalRouteDistance =
            Math.Round(totalDistance,2),


        tripDuration =
            Math.Round(durationMinutes,2)
    });
}



    [HttpGet("/api/dijkstra")]
    public async Task<IActionResult> GetShortestPath(
        double userLat,
        double userLon)
    {

        var suppliers = await _context.Suppliers
            .OrderBy(s => s.SupplierId)
            .Select(s => new SupplierDto
            {
                SupplierId = s.SupplierId,
                Name = s.Name,
                Status = s.Status ?? "Pending",
                Latitude = s.Latitude,
                Longitude = s.Longitude,
                ExpectedKg = s.ExpectedKg,
                ClearGlassKg = s.ClearGlassKg,
                ColouredGlassKg = s.ColouredGlassKg
            })
            .ToListAsync();


        return Ok(suppliers);
    }




    [HttpPost("confirm")]
    public async Task<IActionResult> ConfirmCollection(
        [FromBody] CollectionConfirmDto dto)
    {

        if (dto == null)
            return BadRequest();


        var supplier = await _context.Suppliers
            .FirstOrDefaultAsync(
                s => s.SupplierId == dto.SupplierId
            );


        if (supplier == null)
            return NotFound();


        var collection = new Collection
        {
            SupplierId = dto.SupplierId,

            ClearGlassKg =
                dto.ClearGlassKg > 0
                ? (decimal)dto.ClearGlassKg
                : (decimal)dto.Weight,

            ColouredGlassKg =
                (decimal)dto.ColouredGlassKg,

            Condition =
                string.IsNullOrWhiteSpace(dto.Condition)
                ? "Good"
                : dto.Condition,

            CollectionDate = DateTime.UtcNow
        };



        supplier.ClearGlassKg += 
            (double)collection.ClearGlassKg;


        supplier.ColouredGlassKg += 
            (double)collection.ColouredGlassKg;


        supplier.Status = "Completed";



        _context.Collections.Add(collection);

        _context.Suppliers.Update(supplier);


        await _context.SaveChangesAsync();



        return Ok(new
        {
            message =
            "Collection confirmed successfully"
        });
    }





    private double CalculateDistance(
        double lat1,
        double lon1,
        double lat2,
        double lon2)
    {

        const double earthRadius = 6371;


        double dLat =
            DegreesToRadians(lat2 - lat1);


        double dLon =
            DegreesToRadians(lon2 - lon1);



        double a =
            Math.Sin(dLat / 2) *
            Math.Sin(dLat / 2)

            +

            Math.Cos(DegreesToRadians(lat1))
            *
            Math.Cos(DegreesToRadians(lat2))
            *
            Math.Sin(dLon / 2)
            *
            Math.Sin(dLon / 2);



        double c =
            2 *
            Math.Atan2(
                Math.Sqrt(a),
                Math.Sqrt(1 - a)
            );


        return earthRadius * c;
    }




    private double DegreesToRadians(double degrees)
    {
        return degrees * (Math.PI / 180.0);
    }

}



// DTO

public class CollectionConfirmDto
{
    public string SupplierId { get; set; } = string.Empty;

    public double Weight { get; set; }

    public double ClearGlassKg { get; set; }

    public double ColouredGlassKg { get; set; }

    public string? Condition { get; set; }

    public string? Barcode { get; set; }
}