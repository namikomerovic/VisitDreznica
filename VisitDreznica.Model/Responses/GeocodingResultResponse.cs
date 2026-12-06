namespace VisitDreznica.Model.Responses;

public class GeocodingResultResponse
{
    public string DisplayName { get; set; } = string.Empty;
    public decimal Latitude { get; set; }
    public decimal Longitude { get; set; }
}
