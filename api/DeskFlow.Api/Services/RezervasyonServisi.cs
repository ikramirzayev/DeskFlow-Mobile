using DeskFlow.Api.Data;
using DeskFlow.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace DeskFlow.Api.Services;

public class RezervasyonSonucu
{
    public bool Basarili { get; private init; }
    public string? Hata { get; private init; }
    /// Hata bir çakışmadan (masa ya da kullanıcı o saatte dolu) geldiyse true. API bunu 409 olarak döner.
    public bool Cakisma { get; private init; }
    public Rezervasyon? Rezervasyon { get; private init; }

    public static RezervasyonSonucu Tamam(Rezervasyon rezervasyon) =>
        new() { Basarili = true, Rezervasyon = rezervasyon };

    public static RezervasyonSonucu Hatali(string hata, bool cakisma = false) =>
        new() { Basarili = false, Hata = hata, Cakisma = cakisma };
}

public class BosMasaSonucu
{
    public string? Hata { get; private init; }
    public List<Masa> Masalar { get; private init; } = new();

    public bool Basarili => Hata is null;

    public static BosMasaSonucu Tamam(List<Masa> masalar) => new() { Masalar = masalar };

    public static BosMasaSonucu Hatali(string hata) => new() { Hata = hata };
}

public enum IptalSonucu
{
    Tamam,
    Bulunamadi,
    YetkiYok,
    IptalEdilemez
}

/// Rezervasyon kuralları tek yerde: API bu sınıfı kullanır; kurallar web projesiyle aynıdır.
public class RezervasyonServisi
{
    public const int EnAzDakika = 30;
    public const int EnFazlaSaat = 4;
    public const int EnFazlaGunSonra = 7;

    private readonly AppDbContext _db;

    public RezervasyonServisi(AppDbContext db)
    {
        _db = db;
    }

    /// Zamanlar kullanıcının yerel saatiyle gelir, veritabanına UTC olarak yazılır.
    public async Task<RezervasyonSonucu> OlusturAsync(
        string kullaniciId, int masaId, DateTime baslangic, DateTime bitis)
    {
        var masa = await _db.Masalar
            .Include(m => m.Salon)
            .FirstOrDefaultAsync(m => m.Id == masaId);

        if (masa is null)
        {
            return RezervasyonSonucu.Hatali("Masa bulunamadı.");
        }

        var kuralHatasi = KurallariKontrolEt(masa, baslangic, bitis, DateTime.Now);
        if (kuralHatasi is not null)
        {
            return RezervasyonSonucu.Hatali(kuralHatasi);
        }

        var baslangicUtc = YereldenUtc(baslangic);
        var bitisUtc = YereldenUtc(bitis);

        // İki zaman aralığı çakışır: biri bitmeden öbürü başlıyorsa.
        var masaDolu = await _db.Rezervasyonlar.AnyAsync(r =>
            r.MasaId == masaId &&
            (r.Durum == RezervasyonDurumu.Beklemede || r.Durum == RezervasyonDurumu.Aktif) &&
            r.Baslangic < bitisUtc && baslangicUtc < r.Bitis);

        if (masaDolu)
        {
            return RezervasyonSonucu.Hatali("Bu masa seçilen saatte dolu. Lütfen başka bir saat ya da masa seçin.", cakisma: true);
        }

        var kullaniciMesgul = await _db.Rezervasyonlar.AnyAsync(r =>
            r.KullaniciId == kullaniciId &&
            (r.Durum == RezervasyonDurumu.Beklemede || r.Durum == RezervasyonDurumu.Aktif) &&
            r.Baslangic < bitisUtc && baslangicUtc < r.Bitis);

        if (kullaniciMesgul)
        {
            return RezervasyonSonucu.Hatali("Bu saatte zaten bir rezervasyonunuz var.", cakisma: true);
        }

        var rezervasyon = new Rezervasyon
        {
            KullaniciId = kullaniciId,
            MasaId = masaId,
            Baslangic = baslangicUtc,
            Bitis = bitisUtc,
            Durum = RezervasyonDurumu.Beklemede,
            OlusturmaTarihi = DateTime.UtcNow
        };

        _db.Rezervasyonlar.Add(rezervasyon);
        await _db.SaveChangesAsync();

        return RezervasyonSonucu.Tamam(rezervasyon);
    }

    /// Sadece rezervasyonun sahibi, henüz başlamamış ve aktif durumdaki rezervasyonu iptal edebilir.
    /// Kayıt silinmez, durumu İptal yapılır; böylece geçmişte görünmeye devam eder.
    public async Task<IptalSonucu> IptalEtAsync(int rezervasyonId, string kullaniciId)
    {
        var rezervasyon = await _db.Rezervasyonlar.FindAsync(rezervasyonId);

        if (rezervasyon is null)
        {
            return IptalSonucu.Bulunamadi;
        }

        if (rezervasyon.KullaniciId != kullaniciId)
        {
            return IptalSonucu.YetkiYok;
        }

        if (!IptalEdilebilirMi(rezervasyon, DateTime.UtcNow))
        {
            return IptalSonucu.IptalEdilemez;
        }

        rezervasyon.Durum = RezervasyonDurumu.Iptal;
        await _db.SaveChangesAsync();

        return IptalSonucu.Tamam;
    }

    public static bool IptalEdilebilirMi(Rezervasyon rezervasyon, DateTime simdiUtc) =>
        (rezervasyon.Durum == RezervasyonDurumu.Beklemede || rezervasyon.Durum == RezervasyonDurumu.Aktif) &&
        rezervasyon.Baslangic > simdiUtc;

    /// Veritabanına gitmeden kontrol edilebilen kurallar. Hata yoksa null döner.
    public static string? KurallariKontrolEt(Masa masa, DateTime baslangic, DateTime bitis, DateTime simdi)
    {
        if (!masa.AktifMi || !masa.Salon.AktifMi)
        {
            return "Bu masa şu anda rezervasyona kapalı.";
        }

        return ZamanKurallariniKontrolEt(baslangic, bitis, simdi)
            ?? SalonSaatiniKontrolEt(masa.Salon, baslangic, bitis);
    }

    /// Masadan bağımsız zaman kuralları (süre, gün sınırı, geçmiş). Hata yoksa null döner.
    public static string? ZamanKurallariniKontrolEt(DateTime baslangic, DateTime bitis, DateTime simdi)
    {
        if (bitis <= baslangic)
        {
            return "Bitiş saati başlangıç saatinden sonra olmalıdır.";
        }

        if (baslangic < simdi)
        {
            return "Geçmiş bir zamana rezervasyon yapılamaz.";
        }

        if (baslangic.Date > simdi.Date.AddDays(EnFazlaGunSonra))
        {
            return $"En fazla {EnFazlaGunSonra} gün sonrasına rezervasyon yapılabilir.";
        }

        if (baslangic.Date != bitis.Date)
        {
            return "Rezervasyon aynı gün içinde başlayıp bitmelidir.";
        }

        var sure = bitis - baslangic;
        if (sure < TimeSpan.FromMinutes(EnAzDakika))
        {
            return $"Rezervasyon en az {EnAzDakika} dakika olmalıdır.";
        }

        if (sure > TimeSpan.FromHours(EnFazlaSaat))
        {
            return $"Rezervasyon en fazla {EnFazlaSaat} saat olabilir.";
        }

        return null;
    }

    /// Saat aralığı salonun açılış-kapanış saatleri içinde mi? Hata yoksa null döner.
    public static string? SalonSaatiniKontrolEt(Salon salon, DateTime baslangic, DateTime bitis)
    {
        var acilis = salon.AcilisSaati;
        var kapanis = salon.KapanisSaati;
        if (TimeOnly.FromDateTime(baslangic) < acilis || TimeOnly.FromDateTime(bitis) > kapanis)
        {
            return $"Salon {acilis:HH\\:mm} – {kapanis:HH\\:mm} saatleri arasında açıktır.";
        }

        return null;
    }

    /// Verilen saat aralığında boş olan masaları döner (yerel saat). Saatler geçersizse hata mesajı döner.
    /// Kurallar OlusturAsync ile aynıdır: aktif masa ve salon, salon çalışma saati, çakışan rezervasyon yok.
    public async Task<BosMasaSonucu> BosMasalarAsync(
        DateTime baslangic, DateTime bitis, int? salonId, bool? prizli, bool? sessiz)
    {
        var hata = ZamanKurallariniKontrolEt(baslangic, bitis, DateTime.Now);
        if (hata is not null)
        {
            return BosMasaSonucu.Hatali(hata);
        }

        var baslangicUtc = YereldenUtc(baslangic);
        var bitisUtc = YereldenUtc(bitis);

        var doluMasaIdleri = _db.Rezervasyonlar
            .Where(r => (r.Durum == RezervasyonDurumu.Beklemede || r.Durum == RezervasyonDurumu.Aktif) &&
                        r.Baslangic < bitisUtc && baslangicUtc < r.Bitis)
            .Select(r => r.MasaId);

        var sorgu = _db.Masalar
            .AsNoTracking()
            .Include(m => m.Salon)
            .Where(m => m.AktifMi && m.Salon.AktifMi && !doluMasaIdleri.Contains(m.Id));

        if (salonId is not null)
        {
            sorgu = sorgu.Where(m => m.SalonId == salonId);
        }
        if (prizli is not null)
        {
            sorgu = sorgu.Where(m => m.PrizliMi == prizli);
        }
        if (sessiz is not null)
        {
            sorgu = sorgu.Where(m => m.SessizBolgeMi == sessiz);
        }

        var masalar = await sorgu
            .OrderBy(m => m.Salon.Kat).ThenBy(m => m.Salon.Ad).ThenBy(m => m.MasaNo)
            .ToListAsync();

        // Salon çalışma saati dışında kalan salonların masaları listeye girmez.
        masalar = masalar
            .Where(m => SalonSaatiniKontrolEt(m.Salon, baslangic, bitis) is null)
            .ToList();

        return BosMasaSonucu.Tamam(masalar);
    }

    public static DateTime YereldenUtc(DateTime yerel) =>
        DateTime.SpecifyKind(yerel, DateTimeKind.Local).ToUniversalTime();
}
