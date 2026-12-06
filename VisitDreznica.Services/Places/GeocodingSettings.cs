namespace VisitDreznica.Services.Places;

public sealed class GeocodingSettings
{
    /// <summary>Adresa servisa za pretragu adresa (OpenStreetMap Nominatim).</summary>
    public required string BaseUrl { get; init; }

    /// <summary>Nominatim traži da svaka aplikacija pošalje svoj User-Agent.</summary>
    public required string UserAgent { get; init; }
}
