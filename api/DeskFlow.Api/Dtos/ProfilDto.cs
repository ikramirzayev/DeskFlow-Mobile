namespace DeskFlow.Api.Dtos;

/// GET /api/profil cevabı: kullanıcının bilgileri ve rezervasyon özeti.
public class ProfilDto
{
    public string Email { get; set; } = string.Empty;
    public string Ad { get; set; } = string.Empty;
    public string Soyad { get; set; } = string.Empty;
    public string? OgrenciNo { get; set; }
    public DateTime KayitTarihi { get; set; }
    public IList<string> Roller { get; set; } = new List<string>();
    public RezervasyonOzetiDto Ozet { get; set; } = new();
}

public class RezervasyonOzetiDto
{
    public int Toplam { get; set; }
    public int Yaklasan { get; set; }
    public int Tamamlanan { get; set; }
    public int Gelinmeyen { get; set; }
    public int Iptal { get; set; }
}
