using System.Security.Claims;
using DeskFlow.Api.Data;
using DeskFlow.Api.Dtos;
using DeskFlow.Api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DeskFlow.Api.Controllers;

[ApiController]
[Route("api/profil")]
[Authorize]
public class ProfilController : ControllerBase
{
    private readonly AppDbContext _db;
    private readonly UserManager<Kullanici> _userManager;

    public ProfilController(AppDbContext db, UserManager<Kullanici> userManager)
    {
        _db = db;
        _userManager = userManager;
    }

    // GET /api/profil
    [HttpGet]
    public async Task<ActionResult<ProfilDto>> Getir()
    {
        var kullanici = await GirisYapanKullaniciAsync();
        if (kullanici is null)
        {
            return Unauthorized();
        }

        return Ok(await ProfilOlusturAsync(kullanici));
    }

    // PUT /api/profil  { "ad": "...", "soyad": "...", "ogrenciNo": "..." }
    // 200: güncel profil, 400: doğrulama hatası, 409: öğrenci no başka hesapta.
    [HttpPut]
    public async Task<ActionResult<ProfilDto>> Guncelle(ProfilGuncelleDto dto)
    {
        var kullanici = await GirisYapanKullaniciAsync();
        if (kullanici is null)
        {
            return Unauthorized();
        }

        var ogrenciNo = dto.OgrenciNo.Trim();
        var numaraKullanimda = await _db.Users.AnyAsync(u => u.OgrenciNo == ogrenciNo && u.Id != kullanici.Id);
        if (numaraKullanimda)
        {
            return Conflict(new { mesaj = "Bu öğrenci numarası başka bir hesapta kayıtlı." });
        }

        kullanici.Ad = dto.Ad.Trim();
        kullanici.Soyad = dto.Soyad.Trim();
        kullanici.OgrenciNo = ogrenciNo;

        var sonuc = await _userManager.UpdateAsync(kullanici);
        if (!sonuc.Succeeded)
        {
            return BadRequest(new { mesaj = string.Join(" ", sonuc.Errors.Select(h => h.Description)) });
        }

        return Ok(await ProfilOlusturAsync(kullanici));
    }

    // POST /api/profil/sifre  { "mevcutSifre": "...", "yeniSifre": "..." }
    // 204: değişti, 400: mevcut şifre yanlış ya da yeni şifre kurallara uymuyor.
    [HttpPost("sifre")]
    public async Task<IActionResult> SifreDegistir(SifreDegistirDto dto)
    {
        var kullanici = await GirisYapanKullaniciAsync();
        if (kullanici is null)
        {
            return Unauthorized();
        }

        var sonuc = await _userManager.ChangePasswordAsync(kullanici, dto.MevcutSifre, dto.YeniSifre);
        if (!sonuc.Succeeded)
        {
            // Mesajlar TurkceIdentityHatalari'ndan Türkçe gelir (ör. "Mevcut şifre hatalı.").
            return BadRequest(new { mesaj = string.Join(" ", sonuc.Errors.Select(h => h.Description)) });
        }

        // JWT kullandığımız için oturum yenilemeye gerek yok: elindeki token süresi bitene kadar geçerli.
        return NoContent();
    }

    private async Task<Kullanici?> GirisYapanKullaniciAsync()
    {
        var id = User.FindFirstValue(ClaimTypes.NameIdentifier);
        return id is null ? null : await _userManager.FindByIdAsync(id);
    }

    private async Task<ProfilDto> ProfilOlusturAsync(Kullanici kullanici)
    {
        var simdiUtc = DateTime.UtcNow;

        // Durumlara göre sayıları tek sorguda grupla.
        var sayilar = await _db.Rezervasyonlar
            .Where(r => r.KullaniciId == kullanici.Id)
            .GroupBy(r => r.Durum)
            .Select(g => new { Durum = g.Key, Sayi = g.Count() })
            .ToListAsync();

        int Say(RezervasyonDurumu durum) => sayilar.FirstOrDefault(s => s.Durum == durum)?.Sayi ?? 0;

        var yaklasan = await _db.Rezervasyonlar.CountAsync(r =>
            r.KullaniciId == kullanici.Id &&
            (r.Durum == RezervasyonDurumu.Beklemede || r.Durum == RezervasyonDurumu.Aktif) &&
            r.Bitis > simdiUtc);

        return new ProfilDto
        {
            Email = kullanici.Email ?? string.Empty,
            Ad = kullanici.Ad,
            Soyad = kullanici.Soyad,
            OgrenciNo = kullanici.OgrenciNo,
            KayitTarihi = kullanici.KayitTarihi.ToLocalTime(),
            Roller = await _userManager.GetRolesAsync(kullanici),
            Ozet = new RezervasyonOzetiDto
            {
                Toplam = sayilar.Sum(s => s.Sayi),
                Yaklasan = yaklasan,
                Tamamlanan = Say(RezervasyonDurumu.Tamamlandi),
                Gelinmeyen = Say(RezervasyonDurumu.Gelmedi),
                Iptal = Say(RezervasyonDurumu.Iptal)
            }
        };
    }
}
