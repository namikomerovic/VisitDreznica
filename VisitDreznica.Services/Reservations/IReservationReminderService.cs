namespace VisitDreznica.Services.Reservations;

public interface IReservationReminderService
{
    /// <summary>Šalje podsjetnik (notifikacija + e-mail) za potvrđene rezervacije koje počinju u naredna 24 sata.</summary>
    Task<int> SendDueRemindersAsync(CancellationToken cancellationToken);
}
