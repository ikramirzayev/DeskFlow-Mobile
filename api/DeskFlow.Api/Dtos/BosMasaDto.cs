namespace DeskFlow.Api.Dtos;

/// <summary>Boş masa listesi cevabı: masanın salon adı ve katı da gelir.</summary>
public class BosMasaDto
{
    public int Id { get; set; }
    public string MasaNo { get; set; } = string.Empty;
    public int SalonId { get; set; }
    public string SalonAd { get; set; } = string.Empty;
    public int Kat { get; set; }
    public double X { get; set; }
    public double Y { get; set; }
    public bool PrizliMi { get; set; }
    public bool SessizBolgeMi { get; set; }
    public bool AktifMi { get; set; }
}
