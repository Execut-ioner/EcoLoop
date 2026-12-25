namespace EcoLoopWeb.Components;

// Helper class that all pages use. "static" means that no object is created:
// a page writes DbValues.ContainerTypes or DbValues.DepositFor(...) directly.
public static class DbValues
{
    // Values allowed by the CHECK constraints in EcoLoop_Database.sql.
    // The dropdown lists of the forms show these values, so the user cannot type a wrong one.
    public static string[] ContainerTypes = { "cup", "food box" };
    public static string[] ContainerStatuses = { "at business", "with customer", "in washing", "lost", "retired" };
    public static string[] BusinessTypes = { "cafe", "restaurant", "canteen" };
    public static string[] LoanStatuses = { "open", "returned", "overdue", "lost" };
    public static string[] ReturnConditions = { "clean", "dirty", "damaged" };
    public static string[] TransactionTypes = { "top-up", "deposit charge", "refund" };
    public static string[] PaymentMethods = { "card", "cash", "balance" };
    public static string[] CycleResults = { "passed", "failed" };
    public static string[] UserRoles = { "admin", "staff" };

    // C2: 50 TL for a cup, 100 TL for a food box
    public static decimal DepositFor(string containerType)
    {
        if (containerType == "food box")
            return 100;
        return 50;
    }

    // C4: full refund if returned in 14 days as clean or dirty,
    // half refund if late or damaged
    public static decimal RefundFor(decimal deposit, DateTime borrowDate, DateTime returnDate, string condition)
    {
        bool late = returnDate > borrowDate.AddDays(14);
        if (late || condition == "damaged")
            return deposit / 2;
        return deposit;
    }

    // CSS class for the colored status labels in the tables
    public static string Badge(string value)
    {
        if (value == "returned" || value == "at business" || value == "passed" || value == "top-up" || value == "clean")
            return "status-success";
        if (value == "open" || value == "with customer" || value == "deposit charge" || value == "admin")
            return "status-active";
        if (value == "in washing" || value == "refund" || value == "dirty")
            return "status-warning";
        if (value == "overdue" || value == "lost" || value == "damaged" || value == "failed")
            return "status-danger";
        return "status-neutral";
    }

    // The real database error is the innermost exception
    // (for example the message of a THROW in a trigger)
    public static string ErrorText(Exception ex)
    {
        while (ex.InnerException != null)
            ex = ex.InnerException;
        return ex.Message;
    }
}
