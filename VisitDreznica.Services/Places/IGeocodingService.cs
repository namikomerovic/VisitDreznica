using VisitDreznica.Model.Responses;

namespace VisitDreznica.Services.Places;

public interface IGeocodingService
{
    /// <summary>Pretraga adrese ili naziva mjesta; vraća do 5 lokacija s koordinatama.</summary>
    Task<List<GeocodingResultResponse>> SearchAsync(string query, CancellationToken cancellationToken);
}
