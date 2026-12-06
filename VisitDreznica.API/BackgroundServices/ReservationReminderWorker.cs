using VisitDreznica.Services.Reservations;

namespace VisitDreznica.API.BackgroundServices;

public class ReservationReminderWorker(
    IServiceScopeFactory scopeFactory,
    ILogger<ReservationReminderWorker> logger) : BackgroundService
{
    private static readonly TimeSpan Interval = TimeSpan.FromMinutes(15);

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(Interval);

        do
        {
            try
            {
                using var scope = scopeFactory.CreateScope();
                var reminderService = scope.ServiceProvider.GetRequiredService<IReservationReminderService>();

                var sent = await reminderService.SendDueRemindersAsync(stoppingToken);

                if (sent > 0)
                {
                    logger.LogInformation("Poslano {Count} podsjetnika za sutrašnje rezervacije", sent);
                }
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                logger.LogError(ex, "Greška pri slanju podsjetnika za rezervacije");
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}
