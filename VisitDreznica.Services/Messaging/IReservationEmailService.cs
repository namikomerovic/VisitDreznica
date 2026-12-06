namespace VisitDreznica.Services.Messaging;

public interface IReservationEmailService
{
    Task NotifyStatusChangedAsync(int reservationId);
    Task NotifyReminderAsync(int reservationId);
}