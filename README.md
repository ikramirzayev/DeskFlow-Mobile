# DeskFlow

**Akıllı Çalışma Alanı ve Kütüphane Masa Rezervasyon Uygulaması**

DeskFlow; kütüphane ve çalışma salonlarındaki masaların doluluğunun kat planı üzerinde izlendiği, masaların önceden rezerve edildiği ve masadaki QR kod okutularak check-in yapıldığı bir mobil uygulamadır.

> BLM4587 IOS İle Mobil Uygulama Geliştirme I (Flutter) – 2026–2027 Güz dönem projesi

## Ekip

| Ad Soyad | GitHub |
|---|---|
| İkram İRZAYEV | [@ikramirzayev](https://github.com/ikramirzayev) |
| Ali KARA | [@Ali-kara-hub](https://github.com/Ali-kara-hub) |
| Zeynep Şevval YILDIZ | [@zyldzz](https://github.com/zyldzz) |

Grup liderliği: 1–3. hafta İkram, 4–6. hafta Ali, 7–9. hafta Zeynep.

## Uygulamada neler var

**Öğrenci**
- Kayıt ve giriş; oturum cihazda saklanır, token süresi dolunca otomatik çıkış
- Salonlar ve masalar; masa detayından rezervasyon
- Boş masa arama (tarih, saat, salon, prizli, sessiz) ve sonuçtan dolu formla rezervasyon
- Rezervasyonlarım: yaklaşan / geçmiş sekmeleri, iptal, check-in butonu
- QR ile check-in: kamerayla okutma ya da kodu elle girme
- Profil: rezervasyon özeti, bilgileri düzenleme, şifre değiştirme

**Yönetici** (Yönetim sekmesi yalnızca yöneticiye görünür)
- Salon ve masa ekleme, düzenleme, silme
- Raporlar: son 7 / 14 / 30 gün, günlük sayılar, salon dağılımı, gelmeme oranı, en yoğun saat

## Mimari

```
Flutter (provider · go_router · dio)  ──HTTP + JWT──▶  ASP.NET Core Web API  ──EF Core──▶  PostgreSQL
        mobile/lib                                         api/DeskFlow.Api                deskflow_mobile
```

- `mobile/lib/services/api_service.dart`: bütün istekler buradan geçer. Interceptor her isteğe `Authorization: Bearer <token>` ekler; token'lı bir istek 401 dönerse oturumu kapatır. Hata cevaplarını (`{"mesaj": "..."}`, doğrulama hataları, bağlantı/zaman aşımı) Türkçe mesaja çevirir.
- `mobile/lib/providers/auth_provider.dart`: oturum durumu (başlatılıyor / giriş yapılmadı / giriş yapıldı).
- `mobile/lib/core/router.dart`: adresler; giriş yoksa giriş ekranına, öğrenci `/yonetim` adresine giderse ana sayfaya yönlendirme.
- API'de beklenmeyen bir hata olursa (ör. veritabanı kapalı) hata loglanır ve istemciye sadece `500 {"mesaj": "Sunucuda beklenmeyen bir hata oluştu..."}` döner.

## Depo yapısı

```
DeskFlow-Mobile/
├── api/       # ASP.NET Core Web API (C#, EF Core, PostgreSQL, JWT)
└── mobile/    # Flutter (Dart) Android uygulaması
```

Mobil uygulama veritabanına doğrudan bağlanmaz; tüm verilere `api/` içindeki Web API üzerinden erişir.

Tablolar, ilişkiler ve ER diyagramı için bkz. [docs/VERITABANI.md](docs/VERITABANI.md).

## Teknolojiler

| Parça | Teknoloji |
|---|---|
| Web API | ASP.NET Core Web API, Entity Framework Core, PostgreSQL (Npgsql), Identity + JWT, Swagger |
| Mobil | Flutter (Dart), provider, go_router, dio, flutter_secure_storage, mobile_scanner |
| Platform | Android |

---

## 1. Web API (`api/`)

### Gereksinimler

- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- [PostgreSQL](https://www.postgresql.org/download/) (16 veya üzeri)
- EF Core aracı: `dotnet tool install --global dotnet-ef`

### Veritabanı bağlantısı

Şifre, bağlantı dizesi ve JWT anahtarı **depoya konmaz**. Her geliştirici kendi bilgisayarında [User Secrets](https://learn.microsoft.com/aspnet/core/security/app-secrets) ile ayarlar:

```bash
cd api/DeskFlow.Api
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Host=localhost;Port=5432;Database=deskflow_mobile;Username=postgres;Password=SIFRENIZ"
dotnet user-secrets set "Jwt:Key" "en-az-32-karakterlik-uzun-ve-rastgele-bir-anahtar-yazin"
dotnet user-secrets set "VarsayilanYonetici:Sifre" "yonetici1"
```

- `Jwt:Key`: JWT token'larını imzalayan gizli anahtar, **en az 32 karakter**. Ayarlanmazsa API başlamaz.
- İlk açılışta `Yonetici` ve `Ogrenci` rolleri ile `yonetici@deskflow.local` adresli yönetici hesabı otomatik oluşturulur.

### Kimlik doğrulama uç noktaları

| Yöntem | Adres | Açıklama |
|---|---|---|
| POST | `/api/auth/kayit` | Öğrenci olarak kayıt olur, token döner |
| POST | `/api/auth/giris` | E-posta ve şifreyle giriş, token döner |
| GET | `/api/auth/ben` | Token sahibinin bilgileri (`Authorization: Bearer <token>`) |

### Salon uç noktaları

| Yöntem | Adres | Yetki | Açıklama |
|---|---|---|---|
| GET | `/api/salonlar` | Giriş yapmış herkes | Salon listesi (`masaSayisi` dahil) |
| GET | `/api/salonlar/{id}` | Giriş yapmış herkes | Tek salon, bulunamazsa 404 |
| POST | `/api/salonlar` | Yönetici | Salon ekler, 201 Created döner |
| PUT | `/api/salonlar/{id}` | Yönetici | Salonu günceller |
| DELETE | `/api/salonlar/{id}` | Yönetici | Salonu (ve masalarını) siler; rezervasyon varsa 409 |

Kapanış saati açılış saatinden önceyse 400 döner. Öğrenci token'ıyla POST/PUT/DELETE 403 döner.

### Masa uç noktaları

| Yöntem | Adres | Yetki | Açıklama |
|---|---|---|---|
| GET | `/api/masalar` | Giriş yapmış herkes | Masa listesi. Filtreler: `?salonId=1&prizli=true&sessiz=true` |
| GET | `/api/masalar/{id}` | Giriş yapmış herkes | Tek masa, bulunamazsa 404 |
| POST | `/api/masalar` | Yönetici | Masa ekler (201). QR kod otomatik üretilir (`DESKFLOW-S{salonId}-{masaNo}`) |
| PUT | `/api/masalar/{id}` | Yönetici | Masayı günceller (QR kod değişmez) |
| DELETE | `/api/masalar/{id}` | Yönetici | Masayı siler (204). Rezervasyonu varsa 409 |

Aynı salonda aynı masa numarası varsa veya salon bulunamazsa 400 döner. Öğrenci token'ıyla POST/PUT/DELETE 403 döner.
Swagger sayfasındaki **Authorize** butonuna giriş token'ı yapıştırılarak korumalı uç noktalar denenebilir.

İstekler `api/DeskFlow.Api/DeskFlow.Api.http` dosyasından VS Code **REST Client** eklentisiyle denenebilir.

### Rezervasyon uç noktaları

Hepsi giriş (token) gerektirir. Kurallar web projesindeki `RezervasyonServisi` ile aynıdır: 30 dakika ile 4 saat arası, aynı gün içinde, en fazla 7 gün sonrasına, salonun açılış-kapanış saatleri içinde, masa ve kullanıcı için çakışma yok.

| Yöntem | Adres | Açıklama |
|---|---|---|
| GET | `/api/rezervasyonlar/benim` | Giriş yapan kullanıcının rezervasyonları |
| POST | `/api/rezervasyonlar` | Rezervasyon oluşturur (201). Kural hatasında 400, masa/saat çakışmasında 409. Gövde: `{"masaId":1,"baslangic":"2026-11-27T10:00:00","bitis":"2026-11-27T12:00:00"}` (yerel saat, `Z` olmadan) |
| DELETE | `/api/rezervasyonlar/{id}` | Rezervasyonu iptal eder (204, kayıt silinmez, durumu İptal olur). Kayıt yoksa 404, başkasınınsa 403, başlamışsa 409 |
| GET | `/api/salonlar/{id}/doluluk?tarih=2026-11-27` | O gün salondaki her masanın dolu saat aralıkları (yoksa 404) |

Yeni migration gerekmez; `Rezervasyon` tablosu ilk migration'da vardır.

### Check-in uç noktası

| Yöntem | Adres | Açıklama |
|---|---|---|
| POST | `/api/checkin` | Gövde: `{"qrKod":"..."}`. Başarılıysa 200 ve rezervasyon bilgisi (durum `Aktif` olur, `CheckInKayitlari`'na kayıt düşer). Masa yoksa ya da bekleyen rezervasyon yoksa 404; erken geldiyse ya da geç kaldıysa 400. Hata cevabı `{"mesaj":"..."}` |

Check-in penceresi başlangıçtan 15 dk önce ile 15 dk sonra arasıdır. `DurumGuncelleyici` her dakika: başlangıcından 15 dk geçmiş ve check-in yapılmamış rezervasyonları `Gelmedi`, bitişi geçmiş `Aktif` rezervasyonları `Tamamlandi` yapar.

### Boş masa ve rapor uç noktaları

| Yöntem | Adres | Yetki | Açıklama |
|---|---|---|---|
| GET | `/api/masalar/bos?tarih=2026-12-08&baslangic=10:00&bitis=12:00&salonId=&prizli=&sessiz=` | Giriş yapmış herkes | Seçilen saatte boş masalar (salon adı ve kat ile). Kurallar rezervasyonla aynıdır: aktif masa/salon, salon çalışma saati, çakışma yok. `tarih`, `baslangic`, `bitis` zorunlu; saatler geçersizse 400 `{"mesaj":"..."}` |
| GET | `/api/raporlar/ozet?gun=7` | Yönetici | Son N gün (1–90): günlük rezervasyon sayıları, salon dağılımı, gelmeme oranı, en yoğun saat. İptal edilenler hariç. Öğrenci için 403 |

### Demo verisi (isteğe bağlı, sunum için)

Mobil sunumda Rezervasyonlarım, Profil ve Raporlar ekranları dolu görünsün diye örnek veri yüklenebilir. Şifre ayarını yapın (en az 6 karakter, bir rakam ve bir küçük harf içermeli):

```bash
cd api/DeskFlow.Api
dotnet user-secrets set "Demo:Sifre" "demo123"
```

API **sadece Development ortamında** ve `Rezervasyonlar` tablosu **boşsa** şunları ekler: 3 öğrenci hesabı (`ayse.yilmaz@`, `mehmet.demir@`, `zeynep.kaya@ogr.deskflow.local`; şifre `Demo:Sifre`), son 6 güne yayılmış 24 geçmiş rezervasyon (Tamamlandi, Gelmedi, Iptal; tamamlananlarda check-in kaydı), bugün için biri şu an `Aktif`, ikisi sonraya `Beklemede` rezervasyon. Demo şifresi depoya konmaz; `Demo:Sifre` yoksa hiçbir şey eklenmez. Mobil uygulamaya bu hesaplarla giriş yapılabilir.

Veriyi sıfırlamak için: `dotnet ef database drop`, `dotnet ef database update`, `dotnet run`.

### Profil uç noktaları

Hepsi giriş (token) gerektirir.

| Yöntem | Adres | Açıklama |
|---|---|---|
| GET | `/api/profil` | Ad, soyad, öğrenci no, e-posta, roller ve rezervasyon özeti (toplam, yaklaşan, tamamlanan, gelinmeyen, iptal) |
| PUT | `/api/profil` | Gövde: `{"ad":"...","soyad":"...","ogrenciNo":"23290067"}`. 200 ve güncel profil. Öğrenci no başka hesapta ise 409, kurala uymuyorsa 400 |
| POST | `/api/profil/sifre` | Gövde: `{"mevcutSifre":"...","yeniSifre":"..."}`. 204. Mevcut şifre yanlışsa ya da yeni şifre kurallara uymuyorsa 400 ve Türkçe mesaj |

### Migration ve çalıştırma

```bash
dotnet ef database update
dotnet run
```

API `http://localhost:5137` adresinde çalışır. Swagger: `http://localhost:5137/swagger`

> Not: `IlkMigration` ile `AspNetUsers`, `Salonlar`, `Masalar`, `Rezervasyonlar` ve `CheckInKayitlari` tabloları oluşturulur; örnek olarak 2 salon ve 10 masa eklenir.

---

## 2. Mobil uygulama (`mobile/`)

### Gereksinimler

- [Flutter SDK](https://docs.flutter.dev/get-started/install) – stable kanal, **3.47.7** (`flutter --version` ile kontrol edin)
- Android Studio ve bir Android emülatörü (ya da USB hata ayıklaması açık bir Android telefon)

### Çalıştırma

Önce Web API'yi başlatın (`api/DeskFlow.Api` klasöründe `dotnet run`), sonra:

```bash
cd mobile
flutter pub get
flutter run --android-skip-build-dependency-validation
```

> **Not:** Derleme sırasında Gradle/Android sürüm doğrulamasıyla ilgili hata alırsanız bu parametre gerekir. `mobile_scanner` gibi bir paketin Kotlin derleme hataları (`Unresolved reference ...`) görürseniz önce `flutter clean` ve `flutter pub get` çalıştırıp tekrar deneyin.

Uygulama açılışta cihazda saklı bir oturum varsa doğrudan ana ekrana geçer; yoksa giriş ekranını gösterir. Giriş ve kayıt `/api/auth` uç noktalarını kullanır, JWT cihazda `flutter_secure_storage` ile şifreli saklanır.

### API adresinin ayarlanması

Adres `mobile/lib/core/config.dart` içindedir ve çalıştırırken değiştirilebilir:

| Ortam | Komut |
|---|---|
| Android emülatörü (varsayılan) | `flutter run` → `http://10.0.2.2:5137` |
| Gerçek Android cihaz | `flutter run --dart-define=API_BASE_URL=http://BILGISAYAR_IP:5137` |

Gerçek cihazda telefon ve bilgisayar aynı Wi-Fi ağında olmalıdır; bilgisayarın IP adresi `ipconfig` ile bulunur.

### Test

```bash
flutter analyze
flutter test
```

Testler gerçek sunucuya gitmez: `test/yardimcilar.dart` içindeki sahte HTTP bağlantısı (`KaydedenAdapter`) giden isteği kaydeder ve istenen cevabı döner. Test edilenler: giriş ve oturum, yönlendirme kuralları, salon/masa yönetimi, QR check-in, profil ve şifre, 401'de otomatik çıkış, 500 / bağlantı hatası / zaman aşımı mesajları.

### Ekran görüntüleri

| Giriş | Boş masa arama | QR check-in |
|---|---|---|
| ![Giriş](docs/ekranlar/giris.png) | ![Masa arama](docs/ekranlar/masa-ara.png) | ![Check-in](docs/ekranlar/checkin.png) |

| Rezervasyonlarım | Profil | Raporlar |
|---|---|---|
| ![Rezervasyonlarım](docs/ekranlar/rezervasyonlarim.png) | ![Profil](docs/ekranlar/profil.png) | ![Raporlar](docs/ekranlar/raporlar.png) |

---

## Teknik isterler

BLM4587 dönem projesi kurallarının 7. maddesindeki isterler ve projede nerede karşılandıkları:

| İster | Projede nerede |
|---|---|
| Grubun kendi yazdığı Web API | `api/DeskFlow.Api` (ASP.NET Core Web API) |
| Flutter (Dart) mobil uygulama | `mobile/` |
| En az Android'de çalışır | Android emülatörü ve gerçek cihaz (`10.0.2.2` / `--dart-define=API_BASE_URL`) |
| API ve mobil ayrı klasörlerde | `/api` ve `/mobile` |
| PostgreSQL | Npgsql, veritabanı `deskflow_mobile`; bağlantı dizesi user-secrets'ta |
| ORM ile erişim, migration ile oluşturma | Entity Framework Core: `Data/AppDbContext.cs`, `Migrations/` → `dotnet ef database update` |
| En az 4–5 tablo | `Salonlar`, `Masalar`, `Rezervasyonlar`, `CheckInKayitlari` + Identity tabloları (`AspNetUsers`, `AspNetRoles`, `AspNetUserRoles` …); ayrıntı: [docs/VERITABANI.md](docs/VERITABANI.md) |
| En az bir bire-çok ilişki | Salon 1–N Masa, Masa 1–N Rezervasyon, Kullanıcı 1–N Rezervasyon, Rezervasyon 1–N CheckInKaydi: `AppDbContext.OnModelCreating` |
| En az bir varlık için tam CRUD | Salon (`SalonlarController`) ve Masa (`MasalarController`): GET liste, GET tek, POST, PUT, DELETE |
| Swagger (OpenAPI) ile test | `http://localhost:5137/swagger`, JWT için **Authorize** butonu |
| Mobil yalnızca API üzerinden erişir | Bütün istekler `mobile/lib/services/api_service.dart` (dio) üzerinden; uygulamada veritabanı bağlantısı yok |
| CRUD işlemlerinin tamamı mobilden yapılabilir | Yönetim → Salonlar (`salon_yonetim_screen`, `salon_form_screen`) ve Yönetim → Masalar (`masa_yonetim_screen`, `masa_form_screen`): listeleme, ekleme, düzenleme, silme |
| Mobilde form doğrulama | `validator`'lı formlar: giriş, kayıt, salon ve masa formları, profil düzenleme, şifre değiştirme, check-in kodu |
| API'de veri doğrulama | DTO'larda Data Annotations (`KayitDto`, `GirisDto`, `SalonKaydetDto`, `MasaKaydetDto`, `RezervasyonOlusturDto`, `ProfilGuncelleDto` …); `[ApiController]` geçersiz istekte otomatik 400 döner; iş kuralları `Services/RezervasyonServisi.cs` |
| API üzerinden giriş (JWT) | `AuthController` (`/api/auth/giris`, `/kayit`, `/ben`), `Services/TokenServisi.cs`; token cihazda `flutter_secure_storage` ile saklanır |
| En az iki rol | `Yonetici`, `Ogrenci` (`Models/Roller.cs`, `Data/RolSeed.cs`); API'de `[Authorize(Roles = Roller.Yonetici)]` |
| Yalnızca yöneticiye açık yönetim ekranları | Yönetim sekmesi sadece yöneticiye görünür (`main_shell.dart`), `/yonetim` adresleri `router.dart`'taki yönlendirmeyle korunur |
| En az 5–6 ekran ve gezinme | 19 ekran (`mobile/lib/screens/`), `go_router` ile adresler ve alt menü (`NavigationBar`) |
| Farklı ekran boyutlarında düzgün görünüm | Kaydırılabilir `ListView` / `SingleChildScrollView` düzenler, `Expanded` / `Wrap` ile esnek satırlar |
| Gizli bilgiler depoda yok | Bağlantı dizesi, JWT anahtarı, yönetici ve demo şifresi `dotnet user-secrets` ile |

## Çalışma kuralları

- Herkes kendi GitHub hesabıyla commit ve push yapar.
- Her iş ayrı dalda yapılır (`isim/is-adi`) ve `main`'e Pull Request ile girer.
- İşe başlamadan önce `git checkout main` ve `git pull`.
- Şifre, bağlantı dizesi, JWT anahtarı gibi bilgiler asla commit edilmez.
