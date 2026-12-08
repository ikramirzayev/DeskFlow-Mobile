namespace DeskFlow.Api.Dtos;

/// <summary>Yönetici raporu: son N günün özeti. İptal edilen rezervasyonlar hesaba girmez.</summary>
public class RaporOzetiDto
{
    public int Gun { get; set; }
    public int ToplamRezervasyon { get; set; }

    /// <summary>Gelmedi / (Gelmedi + Aktif + Tamamlandi), yüzde olarak. Payda 0 ise 0.</summary>
    public double GelmemeOrani { get; set; }

    public int GelmeyenSayisi { get; set; }

    /// <summary>Örn. "14:00 – 15:00". Hiç rezervasyon yoksa "-".</summary>
    public string EnYogunSaat { get; set; } = "-";

    public List<GunlukSayiDto> GunlukSayilar { get; set; } = new();
    public List<SalonSayiDto> SalonDagilimi { get; set; } = new();
}

public class GunlukSayiDto
{
    /// <summary>yyyy-MM-dd</summary>
    public string Tarih { get; set; } = string.Empty;
    public int Sayi { get; set; }
}

public class SalonSayiDto
{
    public int SalonId { get; set; }
    public string SalonAd { get; set; } = string.Empty;
    public int Sayi { get; set; }
}
