using DeskFlow.Api.Data;
using DeskFlow.Api.Dtos;
using DeskFlow.Api.Models;
using DeskFlow.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DeskFlow.Api.Controllers;

[ApiController]
[Route("api/raporlar")]
[Authorize(Roles = Roller.Yonetici)]
public class RaporlarController : ControllerBase
{
    private const int EnFazlaGun = 90;

    private readonly AppDbContext _db;

    public RaporlarController(AppDbContext db)
    {
        _db = db;
    }

    // GET /api/raporlar/ozet?gun=7  -> bugün dahil son N gün (yönetici)
    [HttpGet("ozet")]
    public async Task<ActionResult<RaporOzetiDto>> Ozet(int gun = 7)
    {
        if (gun < 1 || gun > EnFazlaGun)
        {
            return BadRequest(new { mesaj = $"Gün sayısı 1 ile {EnFazlaGun} arasında olmalıdır." });
        }

        var bitis = DateOnly.FromDateTime(DateTime.Now);
        var baslangic = bitis.AddDays(-(gun - 1));

        // Günler yerel saate göre; veritabanında UTC tutulduğu için sınırlar UTC'ye çevrilir.
        var baslangicUtc = RezervasyonServisi.YereldenUtc(baslangic.ToDateTime(TimeOnly.MinValue));
        var bitisUtc = RezervasyonServisi.YereldenUtc(bitis.AddDays(1).ToDateTime(TimeOnly.MinValue));

        var kayitlar = await _db.Rezervasyonlar
            .AsNoTracking()
            .Where(r => r.Baslangic >= baslangicUtc && r.Baslangic < bitisUtc &&
                        r.Durum != RezervasyonDurumu.Iptal)
            .Select(r => new { r.Baslangic, r.Durum, r.Masa.SalonId })
            .ToListAsync();

        var yerel = kayitlar
            .Select(r => new { Zaman = r.Baslangic.ToLocalTime(), r.Durum, r.SalonId })
            .ToList();

        var gunlukSayilar = yerel
            .GroupBy(r => DateOnly.FromDateTime(r.Zaman))
            .ToDictionary(g => g.Key, g => g.Count());

        var salonlar = await _db.Salonlar.AsNoTracking().OrderBy(s => s.Ad).ToListAsync();
        var salonSayilari = yerel.GroupBy(r => r.SalonId).ToDictionary(g => g.Key, g => g.Count());

        var gelmeyen = yerel.Count(r => r.Durum == RezervasyonDurumu.Gelmedi);
        var payda = yerel.Count(r =>
            r.Durum == RezervasyonDurumu.Gelmedi ||
            r.Durum == RezervasyonDurumu.Aktif ||
            r.Durum == RezervasyonDurumu.Tamamlandi);

        var enYogun = yerel
            .GroupBy(r => r.Zaman.Hour)
            .OrderByDescending(g => g.Count())
            .ThenBy(g => g.Key)
            .FirstOrDefault();

        var ozet = new RaporOzetiDto
        {
            Gun = gun,
            ToplamRezervasyon = yerel.Count,
            GelmeyenSayisi = gelmeyen,
            GelmemeOrani = payda == 0 ? 0 : Math.Round(gelmeyen * 100.0 / payda, 1),
            EnYogunSaat = enYogun is null ? "-" : $"{enYogun.Key:00}:00 – {(enYogun.Key + 1) % 24:00}:00"
        };

        for (var g = baslangic; g <= bitis; g = g.AddDays(1))
        {
            ozet.GunlukSayilar.Add(new GunlukSayiDto
            {
                Tarih = g.ToString("yyyy-MM-dd"),
                Sayi = gunlukSayilar.GetValueOrDefault(g)
            });
        }

        ozet.SalonDagilimi = salonlar.Select(s => new SalonSayiDto
        {
            SalonId = s.Id,
            SalonAd = s.Ad,
            Sayi = salonSayilari.GetValueOrDefault(s.Id)
        }).ToList();

        return Ok(ozet);
    }
}
