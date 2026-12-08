using System.ComponentModel.DataAnnotations;

namespace DeskFlow.Api.Dtos;

/// POST /api/profil/sifre gövdesi. Yeni şifrenin uzunluk/rakam kurallarını Identity kontrol eder.
public class SifreDegistirDto
{
    [Required(ErrorMessage = "Mevcut şifre zorunludur.")]
    public string MevcutSifre { get; set; } = string.Empty;

    [Required(ErrorMessage = "Yeni şifre zorunludur.")]
    public string YeniSifre { get; set; } = string.Empty;
}
