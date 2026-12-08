using DeskFlow.Api.Dtos;
using DeskFlow.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Api.Controllers;

[ApiController]
[Route("api/masalar/bos")]
[Authorize]
public class BosMasalarController : ControllerBase
{
    private readonly RezervasyonServisi _servis;

    public BosMasalarController(RezervasyonServisi servis)
    {
        _servis = servis;
    }

    // GET /api/masalar/bos?tarih=2026-12-08&baslangic=10:00&bitis=12:00&salonId=1&prizli=true&sessiz=true
    // tarih, baslangic ve bitis zorunlu; saatler yerel saat. Saatler kurallara uymuyorsa 400 { mesaj }.
    [HttpGet]
    public async Task<ActionResult<List<BosMasaDto>>> Listele(
        DateOnly? tarih, TimeOnly? baslangic, TimeOnly? bitis,
        int? salonId, bool? prizli, bool? sessiz)
    {
        if (tarih is null || baslangic is null || bitis is null)
        {
            return BadRequest(new { mesaj = "Tarih, başlangıç ve bitiş saati zorunludur." });
        }

        var sonuc = await _servis.BosMasalarAsync(
            tarih.Value.ToDateTime(baslangic.Value),
            tarih.Value.ToDateTime(bitis.Value),
            salonId, prizli, sessiz);

        if (!sonuc.Basarili)
        {
            return BadRequest(new { mesaj = sonuc.Hata });
        }

        return Ok(sonuc.Masalar.Select(m => new BosMasaDto
        {
            Id = m.Id,
            MasaNo = m.MasaNo,
            SalonId = m.SalonId,
            SalonAd = m.Salon.Ad,
            Kat = m.Salon.Kat,
            X = m.X,
            Y = m.Y,
            PrizliMi = m.PrizliMi,
            SessizBolgeMi = m.SessizBolgeMi,
            AktifMi = m.AktifMi
        }).ToList());
    }
}
