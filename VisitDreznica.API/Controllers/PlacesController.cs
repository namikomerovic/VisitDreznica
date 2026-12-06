using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VisitDreznica.Model.Constants;
using VisitDreznica.API.Controllers.Base;
using VisitDreznica.Model.Requests;
using VisitDreznica.Model.Responses;
using VisitDreznica.Model.SearchObjects;
using VisitDreznica.Services.Database.Entities;
using VisitDreznica.Services.Images;
using VisitDreznica.Services.Places;

namespace VisitDreznica.API.Controllers;

public class PlacesController(
    IPlaceService service,
    IGalleryImageService<Place, PlaceImage> galleryService,
    IGeocodingService geocodingService)
    : GalleryCrudController<Place, PlaceImage, PlaceResponse, PlaceSearchObject, PlaceUpsertRequest, PlaceUpsertRequest>(service, galleryService)
{
    /// <summary>Pretraga adrese za odabir lokacije mjesta na karti.</summary>
    [HttpGet("geocode")]
    [Authorize(Roles = AppRoles.Admin)]
    public Task<List<GeocodingResultResponse>> Geocode([FromQuery] string query, CancellationToken cancellationToken) =>
        geocodingService.SearchAsync(query, cancellationToken);
}