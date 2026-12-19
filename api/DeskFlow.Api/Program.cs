using System.Text;
using DeskFlow.Api.Data;
using DeskFlow.Api.Models;
using DeskFlow.Api.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();

builder.Services.AddDbContext<AppDbContext>(o =>
    o.UseNpgsql(builder.Configuration.GetConnectionString("DefaultConnection")));

builder.Services
    .AddIdentityCore<Kullanici>(o =>
    {
        o.Password.RequiredLength = 6;
        o.Password.RequireDigit = true;
        o.Password.RequireLowercase = true;
        o.Password.RequireUppercase = false;
        o.Password.RequireNonAlphanumeric = false;
        o.User.RequireUniqueEmail = true;
    })
    .AddRoles<IdentityRole>()
    .AddEntityFrameworkStores<AppDbContext>()
    .AddErrorDescriber<TurkceIdentityHatalari>();

var jwtAnahtari = builder.Configuration["Jwt:Key"];
if (string.IsNullOrWhiteSpace(jwtAnahtari) || jwtAnahtari.Length < 32)
{
    throw new InvalidOperationException(
        "Jwt:Key ayarlanmamış ya da 32 karakterden kısa. README'deki user-secrets adımına bakın.");
}

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(o =>
    {
        o.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = builder.Configuration["Jwt:Issuer"],
            ValidateAudience = true,
            ValidAudience = builder.Configuration["Jwt:Audience"],
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtAnahtari)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromMinutes(1)
        };
    });

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(o =>
{
    o.SwaggerDoc("v1", new OpenApiInfo { Title = "DeskFlow API", Version = "v1" });

    // Swagger'da "Authorize" butonu: giriş token'ı buraya yapıştırılır.
    o.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Description = "Giriş yapınca dönen token'ı yapıştırın (başına 'Bearer ' yazmayın).",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT"
    });

    o.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" }
            },
            Array.Empty<string>()
        }
    });
});

builder.Services.AddAuthorization();
builder.Services.AddScoped<TokenServisi>();
builder.Services.AddScoped<RezervasyonServisi>();
builder.Services.AddScoped<CheckInServisi>();

// Her dakika Gelmedi / Tamamlandi durumlarını günceller (içinde IServiceScopeFactory ile scope açar).
builder.Services.AddHostedService<DurumGuncelleyici>();

var app = builder.Build();

try
{
    await RolSeed.CalistirAsync(app.Services);
}
catch (Exception ex)
{
    app.Logger.LogWarning(ex, "Roller oluşturulamadı. Veritabanı hazır mı? (dotnet ef database update)");
}

// Demo verisi: sadece Development'ta, Rezervasyonlar boşken ve "Demo:Sifre" ayarlıysa yüklenir.
if (app.Environment.IsDevelopment())
{
    try
    {
        await DemoVeri.YukleAsync(app.Services);
    }
    catch (Exception ex)
    {
        app.Logger.LogWarning(ex, "Demo verisi yüklenemedi.");
    }
}

// Beklenmeyen bir hata (ör. veritabanı kapalı) olursa: hata loglanır, istemciye sadece
// Türkçe bir mesaj döner. Yığın izi (stack trace) dışarı sızmaz; Flutter bu mesajı ekranda gösterir.
app.UseExceptionHandler(hataDali =>
{
    hataDali.Run(async context =>
    {
        var hata = context.Features.Get<IExceptionHandlerFeature>()?.Error;
        app.Logger.LogError(hata, "İşlenmeyen hata: {Yol}", context.Request.Path);

        context.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await context.Response.WriteAsJsonAsync(new { mesaj = "Sunucuda beklenmeyen bir hata oluştu. Lütfen biraz sonra tekrar deneyin." });
    });
});

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

app.Run();
