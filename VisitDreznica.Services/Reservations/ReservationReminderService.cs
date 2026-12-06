using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using VisitDreznica.Model.Enums;
using VisitDreznica.Services.Database;
using VisitDreznica.Services.Messaging;
using VisitDreznica.Services.Notifications;

namespace VisitDreznica.Services.Reservations;

public class ReservationReminderService(
    VisitDreznicaDbContext dbContext,
    IReservationEmailService reservationEmailService,
    INotificationPublisher notificationPublisher,
    ILogger<ReservationReminderService> logger) : IReservationReminderService
{
    private static readonly TimeSpan ReminderWindow = TimeSpan.FromHours(24);
    private const int BatchSize = 50;

    public async Task<int> SendDueRemindersAsync(CancellationToken cancellationToken)
    {
        var now = DateTime.UtcNow;
        var until = now.Add(ReminderWindow);

        var due = await dbContext.Reservations
            .Where(x => x.Status == ReservationStatus.Confirmed &&
                        x.ReminderSentAt == null &&
                        x.StartTime > now &&
                        x.StartTime <= until)
            .OrderBy(x => x.StartTime)
            .Take(BatchSize)
            .ToListAsync(cancellationToken);

        foreach (var reservation in due)
        {
            reservation.ReminderSentAt = now;
        }

        // Prvo se označi da je podsjetnik poslan, da se ne bi slao dvaput ako slanje pukne na pola.
        await dbContext.SaveChangesAsync(cancellationToken);

        foreach (var reservation in due)
        {
            try
            {
                await notificationPublisher.ReservationReminderAsync(reservation.Id);
                await reservationEmailService.NotifyReminderAsync(reservation.Id);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                logger.LogError(ex, "Podsjetnik za rezervaciju {ReservationId} nije poslan", reservation.Id);
            }
        }

        return due.Count;
    }
}
