using System.ComponentModel.DataAnnotations;

namespace DeskFlow.Api.Dtos;

/// PUT /api/profil gövdesi. Kurallar KayitDto ile aynı; e-posta değiştirilemez.
public class ProfilGuncelleDto
{
    [Required(ErrorMessage = "Ad zorunludur.")]
    [StringLength(50, ErrorMessage = "Ad en fazla 50 karakter olabilir.")]
    public string Ad { get; set; } = string.Empty;

    [Required(ErrorMessage = "Soyad zorunludur.")]
    [StringLength(50, ErrorMessage = "Soyad en fazla 50 karakter olabilir.")]
    public string Soyad { get; set; } = string.Empty;

    [Required(ErrorMessage = "Öğrenci numarası zorunludur.")]
    [RegularExpression(@"^\d{8,11}$", ErrorMessage = "Öğrenci numarası 8–11 haneli bir sayı olmalıdır.")]
    public string OgrenciNo { get; set; } = string.Empty;
}
