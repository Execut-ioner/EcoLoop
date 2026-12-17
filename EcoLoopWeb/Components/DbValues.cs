namespace EcoLoopWeb.Components;

// Allowed values of the columns that have a CHECK constraint in EcoLoop_Database.sql.
// The forms use these lists, so a user can only pick a value the database accepts.
public static class DbValues
{
    public static readonly string[] ContainerTypes = { "cup", "food box" };
    public static readonly string[] ContainerStatuses = { "at business", "with customer", "in washing", "lost", "retired" };
    public static readonly string[] BusinessTypes = { "cafe", "restaurant", "canteen" };
    public static readonly string[] LoanStatuses = { "open", "returned", "overdue", "lost" };
    public static readonly string[] ReturnConditions = { "clean", "dirty", "damaged" };
    public static readonly string[] TransactionTypes = { "top-up", "deposit charge", "refund" };
    public static readonly string[] PaymentMethods = { "card", "cash", "balance" };
    public static readonly string[] CycleResults = { "passed", "failed" };
    public static readonly string[] UserRoles = { "admin", "staff" };

    // C2: the deposit depends on the container kind.
    public static decimal DepositFor(string? containerType) => containerType == "food box" ? 100m : 50m;

    // C4: full refund if returned by the due date (14 days) in clean or dirty condition,
    // otherwise (late or damaged) half of the deposit.
    public static decimal RefundFor(decimal deposit, DateTime borrowed, DateTime returned, string? condition)
    {
        bool late = returned > borrowed.AddDays(14);
        return (late || condition == "damaged") ? Math.Round(deposit / 2, 2) : deposit;
    }

    // Colour of the small status labels in the tables.
    public static string Badge(string? value) => (value ?? "").Trim().ToLowerInvariant() switch
    {
        "open" or "with customer" or "deposit charge" or "admin" => "status-active",
        "returned" or "at business" or "passed" or "top-up" or "clean" => "status-success",
        "in washing" or "refund" or "dirty" => "status-warning",
        "overdue" or "lost" or "damaged" or "failed" => "status-danger",
        _ => "status-neutral"
    };

    // The real reason of a database error (for example a trigger's THROW message).
    public static string ErrorText(Exception ex)
    {
        while (ex.InnerException != null) ex = ex.InnerException;
        return ex.Message;
    }
}
