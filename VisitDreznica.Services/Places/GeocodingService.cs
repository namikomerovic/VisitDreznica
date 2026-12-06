using System.Globalization;
using System.Net.Http.Json;
using System.Text.Json.Serialization;
using Microsoft.Extensions.Logging;
using VisitDreznica.Model.Exceptions;
using VisitDreznica.Model.Responses;

namespace VisitDreznica.Services.Places;

public class GeocodingService(
    IHttpClientFactory httpClientFactory,
    GeocodingSettings settings,
    ILogger<GeocodingService> logger) : IGeocodingService
{
    public const string HttpClientName = "Geocoding";
    private const int MaxResults = 5;

    public async Task<List<GeocodingResultResponse>> SearchAsync(string query, CancellationToken cancellationToken)
    {
        var trimmed = query.Trim();

        if (trimmed.Length < 3)
        {
            throw new BusinessException("Unesite najmanje 3 znaka za pretragu adrese.");
        }

        var client = httpClientFactory.CreateClient(HttpClientName);
        var url = $"{settings.BaseUrl.TrimEnd('/')}/search?format=json&limit={MaxResults}&countrycodes=ba&q={Uri.EscapeDataString(trimmed)}";

        using var request = new HttpRequestMessage(HttpMethod.Get, url);
        request.Headers.UserAgent.ParseAdd(settings.UserAgent);

        try
        {
            using var response = await client.SendAsync(request, cancellationToken);
            response.EnsureSuccessStatusCode();

            var results = await response.Content.ReadFromJsonAsync<List<NominatimResult>>(cancellationToken) ?? [];

            return results
                .Select(x => new GeocodingResultResponse
                {
                    DisplayName = x.DisplayName,
                    Latitude = Math.Round(decimal.Parse(x.Lat, CultureInfo.InvariantCulture), 6),
                    Longitude = Math.Round(decimal.Parse(x.Lon, CultureInfo.InvariantCulture), 6)
                })
                .ToList();
        }
        catch (HttpRequestException ex)
        {
            logger.LogWarning(ex, "Pretraga adrese '{Query}' nije uspjela", trimmed);
            throw new BusinessException("Pretraga adrese trenutno nije dostupna. Lokaciju odaberite klikom na kartu.");
        }
    }

    private sealed class NominatimResult
    {
        [JsonPropertyName("display_name")]
        public string DisplayName { get; set; } = string.Empty;

        [JsonPropertyName("lat")]
        public string Lat { get; set; } = "0";

        [JsonPropertyName("lon")]
        public string Lon { get; set; } = "0";
    }
}
