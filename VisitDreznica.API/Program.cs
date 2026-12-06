using DotNetEnv;
using Mapster;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Scalar.AspNetCore;
using Microsoft.AspNetCore.Localization;
using System.Globalization;
using System.Security.Claims;
using System.Text;
using VisitDreznica.API.Configuration;
using VisitDreznica.API.ErrorHandling;
using VisitDreznica.API.Security;
using VisitDreznica.Model.Constants;
using VisitDreznica.Model.Resources;
using VisitDreznica.Services.Activities;
using VisitDreznica.Services.Auth;
using VisitDreznica.Services.Database;
using VisitDreznica.Services.Database.Seed;
using VisitDreznica.Services.Equipments;
using VisitDreznica.Services.Images;
using VisitDreznica.Services.Locations;
using VisitDreznica.Services.Lookups;
using VisitDreznica.Services.NewsItems;
using VisitDreznica.Services.Places;
using VisitDreznica.Services.Rooms;
using VisitDreznica.Services.Security;
using VisitDreznica.Services.Users;
using VisitDreznica.Services.Reservations;
using VisitDreznica.Services.Payments;
using VisitDreznica.API.BackgroundServices;
using VisitDreznica.Services.Messaging;
using VisitDreznica.Services.Interactions;
using VisitDreznica.Services.Recommendations;
using VisitDreznica.Services.Notifications;
using VisitDreznica.Services.Reports;

// Učitava .env u environment varijable. U Dockeru .env fajla nema,
// pa vrijednosti dolaze iz docker-compose (NoClobber ih ne pregazi).
Env.NoClobber().TraversePath().Load();

QuestPDF.Settings.License = QuestPDF.Infrastructure.LicenseType.Community;

var builder = WebApplication.CreateBuilder(args);

// ---------- Konfiguracija ----------
var jwtSettings = builder.Configuration.GetJwtSettings();
builder.Services.AddSingleton(jwtSettings);
builder.Services.AddSingleton(builder.Configuration.GetReservationSettings());
builder.Services.AddSingleton(builder.Configuration.GetPasswordResetSettings());
var paymentSettings = builder.Configuration.GetPaymentSettings();
builder.Services.AddSingleton(paymentSettings);
builder.Services.AddHttpClient("Stripe");
builder.Services.AddSingleton<Stripe.IStripeClient>(serviceProvider =>
{
    var httpClient = serviceProvider.GetRequiredService<IHttpClientFactory>().CreateClient("Stripe");
    return new Stripe.StripeClient(paymentSettings.SecretKey, httpClient: new Stripe.SystemNetHttpClient(httpClient));
});

// ---------- Baza ----------
builder.Services.AddDbContext<VisitDreznicaDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetSqlConnectionString()));
builder.Services.AddScoped<DbSeeder>();

// ---------- Sigurnost ----------
builder.Services.AddMemoryCache();
builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<ICurrentUser, HttpCurrentUser>();
builder.Services.AddScoped<IPasswordHasher, PasswordHasher>();
builder.Services.AddScoped<ISessionService, SessionService>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IPasswordResetService, PasswordResetService>();
builder.Services.AddScoped(typeof(ILookupService<>), typeof(LookupService<>));
builder.Services.AddScoped<IGuideService, GuideService>();
builder.Services.AddScoped<IRoomService, RoomService>();
builder.Services.AddScoped<IEquipmentService, EquipmentService>();
builder.Services.AddScoped(typeof(IEntityImageService<>), typeof(EntityImageService<>));
builder.Services.AddScoped<IActivityService, ActivityService>();
builder.Services.AddScoped<IActivitySlotService, ActivitySlotService>();
builder.Services.AddScoped<IPlaceService, PlaceService>();
builder.Services.AddSingleton(builder.Configuration.GetGeocodingSettings());
builder.Services.AddHttpClient(GeocodingService.HttpClientName, client => client.Timeout = TimeSpan.FromSeconds(10));
builder.Services.AddScoped<IGeocodingService, GeocodingService>();
builder.Services.AddScoped(typeof(IGalleryImageService<,>), typeof(GalleryImageService<,>));
builder.Services.AddScoped<INewsService, NewsService>();
builder.Services.AddScoped<IUserService, UserService>();
builder.Services.AddScoped<IReservationService, ReservationService>();
builder.Services.AddScoped<IRoomReservationService, RoomReservationService>();
builder.Services.AddScoped<IEquipmentReservationService, EquipmentReservationService>();
builder.Services.AddScoped<IActivityReservationService, ActivityReservationService>();
builder.Services.AddScoped<IPaymentService, PaymentService>();
builder.Services.AddScoped<IReservationPaymentService, ReservationPaymentService>();
builder.Services.AddScoped<IReservationExpiryService, ReservationExpiryService>();
builder.Services.AddHostedService<ReservationExpiryWorker>();
builder.Services.AddScoped<IReservationReminderService, ReservationReminderService>();
builder.Services.AddHostedService<ReservationReminderWorker>();
builder.Services.AddSingleton(builder.Configuration.GetRabbitMqSettings());
builder.Services.AddSingleton<IEmailQueue, RabbitMqEmailQueue>();
builder.Services.AddScoped<IReservationEmailService, ReservationEmailService>();
builder.Services.AddScoped<IReviewService, ReviewService>();
builder.Services.AddScoped<IFavoriteService, FavoriteService>();
builder.Services.AddScoped<IContentViewService, ContentViewService>();
builder.Services.AddSingleton<IRecommenderModelStore, RecommenderModelStore>();
builder.Services.AddScoped<IRecommenderTrainer, RecommenderTrainer>();
builder.Services.AddScoped<IRecommendationService, RecommendationService>();
builder.Services.AddHostedService<RecommenderTrainingWorker>();
builder.Services.AddScoped<INotificationPublisher, NotificationPublisher>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<IReportService, ReportService>();
builder.Services.AddScoped<IReportPdfService, ReportPdfService>();

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.MapInboundClaims = false;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = jwtSettings.Issuer,
            ValidateAudience = true,
            ValidAudience = jwtSettings.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.Secret)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30),
            NameClaimType = ClaimTypes.Name,
            RoleClaimType = ClaimTypes.Role
        };
        options.Events = new JwtBearerEvents
        {
            OnTokenValidated = async context =>
            {
                var sessionService = context.HttpContext.RequestServices.GetRequiredService<ISessionService>();
                var sessionIdValue = context.Principal?.FindFirstValue(AppClaims.SessionId);

                if (!Guid.TryParse(sessionIdValue, out var sessionId) || !await sessionService.IsActiveAsync(sessionId))
                {
                    context.Fail("Sesija nije aktivna.");
                }
            }
        };
    });
builder.Services.AddAuthorization();

// ---------- Aplikacijski servisi ----------
TypeAdapterConfig.GlobalSettings.Scan(typeof(RoomService).Assembly);
builder.Services.AddMapster();
builder.Services.AddScoped<ICountryService, CountryService>();
builder.Services.AddScoped<ICityService, CityService>();

// ---------- API ----------
// Jezik poruka (greške, validacija) prema zaglavlju Accept-Language: bs (zadano) ili en.
builder.Services.AddLocalization();
builder.Services.AddControllers()
    .AddDataAnnotationsLocalization(options =>
        options.DataAnnotationLocalizerProvider = (_, factory) => factory.Create(typeof(SharedResource)));
builder.Services.AddOpenApi(options => options.AddDocumentTransformer<BearerSecuritySchemeTransformer>());
builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();

var app = builder.Build();

// Mijenja se samo jezik poruka (UI culture); formati brojeva i datuma na serveru ostaju isti.
app.UseRequestLocalization(options =>
{
    options.DefaultRequestCulture = new RequestCulture(CultureInfo.CurrentCulture, new CultureInfo("bs"));
    options.SupportedCultures = [CultureInfo.CurrentCulture];
    options.SupportedUICultures = [new CultureInfo("bs"), new CultureInfo("en")];
});

app.UseExceptionHandler();

await using (var scope = app.Services.CreateAsyncScope())
{
    var dbContext = scope.ServiceProvider.GetRequiredService<VisitDreznicaDbContext>();
    await dbContext.Database.MigrateAsync();

    var seeder = scope.ServiceProvider.GetRequiredService<DbSeeder>();
    await seeder.SeedAsync();
}

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
    app.MapScalarApiReference();
}

app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();

await app.RunAsync();