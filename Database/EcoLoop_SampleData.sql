-- EcoLoop sample data (CMPE 232 Term Project, group Loopsters)
-- Run AFTER EcoLoop_Database.sql, on an empty EcoLoopDB.
-- Every row goes through the same constraints and triggers as the application:
-- containers are cleaned before they are lent (C1/C6), deposits are charged
-- and refunded with DEPOSIT_TRANSACTION rows (C2/C4), loans follow C3/C5.
-- Dates are relative to the day the script is run, so the dashboard always
-- shows the last 6 months.

USE EcoLoopDB;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF EXISTS (SELECT * FROM CUSTOMER) OR EXISTS (SELECT * FROM CONTAINER)
   OR EXISTS (SELECT * FROM PARTNER_BUSINESS)
BEGIN
    PRINT 'EcoLoopDB already has data, so the sample data was not added.';
    RETURN;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @B TABLE (N INT PRIMARY KEY, ID INT);   -- partner businesses
    DECLARE @F TABLE (N INT PRIMARY KEY, ID INT);   -- washing facilities
    DECLARE @C TABLE (N INT PRIMARY KEY, ID INT);   -- customers
    DECLARE @Boxes TABLE (N INT PRIMARY KEY, ID INT);   -- containers

    -----------------------------------------------------------------
    -- partner businesses, washing facilities, customers
    -----------------------------------------------------------------
    INSERT INTO PARTNER_BUSINESS (Name, Type, Address, District, ContactPhone, JoinDate) VALUES
    (N'Green Bean Cafe',       'cafe',       N'Tunalı Hilmi Cad. No:42',      N'Çankaya',      '03125550101', DATEADD(MONTH, -7, GETDATE())),
    (N'Anadolu Lokantası',     'restaurant', N'Atatürk Bulvarı No:88',        N'Kızılay',      '03125550102', DATEADD(MONTH, -7, GETDATE())),
    (N'Campus Canteen',        'canteen',    N'Ziya Gökalp Cad. No:30',       N'Kolej',        '03125550103', DATEADD(MONTH, -7, GETDATE())),
    (N'Bahçeli Coffee Corner', 'cafe',       N'7. Cadde No:21',               N'Bahçelievler', '03125550104', DATEADD(MONTH, -6, GETDATE()));
    INSERT INTO @B SELECT ROW_NUMBER() OVER (ORDER BY BusinessID), BusinessID FROM PARTNER_BUSINESS;

    INSERT INTO WASHING_FACILITY (Name, Address, DailyCapacity, HygieneCertificateNo) VALUES
    (N'EcoWash Ostim',        N'Ostim OSB 1234. Sok. No:5, Yenimahalle', 800, 'HYG-2026-0141'),
    (N'CleanCycle Etimesgut', N'Etimesgut Sanayi Sitesi No:17',          500, 'HYG-2026-0287');
    INSERT INTO @F SELECT ROW_NUMBER() OVER (ORDER BY FacilityID), FacilityID FROM WASHING_FACILITY;

    INSERT INTO CUSTOMER (FirstName, LastName, Email, Phone, RegistrationDate) VALUES
    (N'Ayşe',   N'Yılmaz',  'ayse.yilmaz@example.com',  '05551110001', DATEADD(MONTH, -7, GETDATE())),
    (N'Mehmet', N'Demir',   'mehmet.demir@example.com', '05551110002', DATEADD(MONTH, -7, GETDATE())),
    (N'Zeynep', N'Kaya',    'zeynep.kaya@example.com',  '05551110003', DATEADD(MONTH, -7, GETDATE())),
    (N'Can',    N'Öztürk',  'can.ozturk@example.com',   '05551110004', DATEADD(MONTH, -7, GETDATE())),
    (N'Elif',   N'Çelik',   'elif.celik@example.com',   '05551110005', DATEADD(MONTH, -6, GETDATE())),
    (N'Emre',   N'Arslan',  'emre.arslan@example.com',  '05551110006', DATEADD(MONTH, -6, GETDATE())),
    (N'Selin',  N'Doğan',   'selin.dogan@example.com',  '05551110007', DATEADD(MONTH, -6, GETDATE())),
    (N'Burak',  N'Şahin',   'burak.sahin@example.com',  '05551110008', DATEADD(MONTH, -6, GETDATE())),
    (N'Deniz',  N'Aydın',   'deniz.aydin@example.com',  '05551110009', DATEADD(MONTH, -5, GETDATE())),
    (N'Ece',    N'Koç',     'ece.koc@example.com',      '05551110010', DATEADD(MONTH, -5, GETDATE())),
    (N'Kerem',  N'Polat',   'kerem.polat@example.com',  '05551110011', DATEADD(MONTH, -5, GETDATE())),
    (N'İrem',   N'Güneş',   'irem.gunes@example.com',   '05551110012', DATEADD(MONTH, -5, GETDATE()));
    INSERT INTO @C SELECT ROW_NUMBER() OVER (ORDER BY CustomerID), CustomerID FROM CUSTOMER;

    -- first top-up of every customer (balance is calculated by UPDATE_BALANCE)
    INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
    SELECT ID, NULL, DATEADD(HOUR, N, DATEADD(MONTH, -6, GETDATE())), 300, 'top-up',
           CASE WHEN N % 3 = 0 THEN 'cash' ELSE 'card' END
    FROM @C;

    -----------------------------------------------------------------
    -- 30 containers (cups and food boxes) and their first cleaning cycle
    -----------------------------------------------------------------
    DECLARE @i INT = 1, @id INT, @type VARCHAR(10);
    DECLARE @start DATE = CAST(DATEADD(MONTH, -6, GETDATE()) AS DATE);

    WHILE @i <= 30
    BEGIN
        SET @type = CASE WHEN @i % 5 IN (0, 3) THEN 'food box' ELSE 'cup' END;

        -- a new container starts as 'in washing' (column default)
        INSERT INTO CONTAINER (ContainerType, Material, Volume, PurchaseDate)
        VALUES (@type,
                CASE WHEN @type = 'cup'
                     THEN CASE WHEN @i % 4 = 0 THEN 'Stainless Steel' ELSE 'Polypropylene' END
                     ELSE CASE WHEN @i % 2 = 0 THEN 'Glass' ELSE 'Polypropylene' END END,
                CASE WHEN @type = 'cup'
                     THEN CASE @i % 3 WHEN 0 THEN 350 WHEN 1 THEN 400 ELSE 500 END
                     ELSE CASE WHEN @i % 2 = 0 THEN 750 ELSE 1000 END END,
                DATEADD(DAY, -10, @start));
        SET @id = SCOPE_IDENTITY();
        INSERT INTO @Boxes VALUES (@i, @id);

        IF @type = 'cup'
            INSERT INTO CUP (ContainerID, HasLid) VALUES (@id, CASE WHEN @i % 3 = 0 THEN 0 ELSE 1 END);
        ELSE
            INSERT INTO FOOD_BOX (ContainerID, CompartmentCount, IsMicrowaveSafe)
            VALUES (@id, 1 + @i % 3, CASE WHEN @i % 2 = 0 THEN 1 ELSE 0 END);

        IF @i <= 27
        BEGIN
            -- C1/C6: passed first cycle, then the container goes to a business
            INSERT INTO CLEANING_CYCLE (ContainerID, CycleNumber, FacilityID, CycleDate, Temperature, Result)
            VALUES (@id, 1, (SELECT ID FROM @F WHERE N = 1 + @i % 2), @start, 82 + @i % 8, 'passed');

            UPDATE CONTAINER
            SET Status = 'at business', BusinessID = (SELECT ID FROM @B WHERE N = 1 + (@i - 1) % 4)
            WHERE ContainerID = @id;
        END
        ELSE IF @i = 28
            -- a failed cycle: this container stays in washing
            INSERT INTO CLEANING_CYCLE (ContainerID, CycleNumber, FacilityID, CycleDate, Temperature, Result)
            VALUES (@id, 1, (SELECT ID FROM @F WHERE N = 1), @start, 55, 'failed');
        -- containers 29 and 30 are never cleaned (query P3)

        SET @i += 1;
    END;

    -- container 30 is retired
    UPDATE CONTAINER SET Status = 'retired' WHERE ContainerID = (SELECT ID FROM @Boxes WHERE N = 30);

    -----------------------------------------------------------------
    -- finished loans of the last 6 months (borrow -> charge -> return -> refund -> clean)
    -----------------------------------------------------------------
    DECLARE @Months TABLE (Idx INT PRIMARY KEY, Cnt INT);
    INSERT INTO @Months VALUES (0, 8), (1, 11), (2, 14), (3, 13), (4, 15), (5, 4);

    DECLARE @month0 DATE = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    DECLARE @m INT = 0, @j INT, @k INT = 0, @cnt INT, @span INT, @mstart DATETIME;
    DECLARE @cust INT, @cont INT, @biz INT, @loan INT, @cyc INT;
    DECLARE @dep DECIMAL(10,2), @refund DECIMAL(10,2), @days INT, @cond VARCHAR(10);
    DECLARE @borrow DATETIME, @ret DATETIME;

    WHILE @m <= 5
    BEGIN
        SET @mstart = DATEADD(MONTH, @m - 5, @month0);
        SET @cnt = (SELECT Cnt FROM @Months WHERE Idx = @m);
        SET @span = DATEDIFF(DAY, @mstart, DATEADD(MONTH, 1, @mstart)) - 1;
        IF @m = 5
        BEGIN
            -- this month: only loans that started at least 3 days ago
            SET @span = DAY(GETDATE()) - 4;
            IF @span < 1 SET @cnt = 0;
        END;

        SET @j = 0;
        WHILE @j < @cnt
        BEGIN
            SET @borrow = DATEADD(MINUTE, @j * @span * 1440 / @cnt + 540 + (@k * 47) % 600, @mstart);
            SET @cust = (SELECT ID FROM @C WHERE N = 1 + (@k * 5) % 12);

            SELECT TOP 1 @cont = ContainerID, @type = ContainerType, @biz = BusinessID
            FROM CONTAINER
            WHERE Status = 'at business'
            ORDER BY (ContainerID * 7 + @k * 13) % 29, ContainerID;

            SET @dep = CASE WHEN @type = 'food box' THEN 100 ELSE 50 END;   -- C2

            IF (SELECT DepositBalance FROM CUSTOMER WHERE CustomerID = @cust) < @dep
                INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
                VALUES (@cust, NULL, DATEADD(HOUR, -3, @borrow), 200, 'top-up', 'card');

            -- borrowing (BORROW_RULES moves the container to the customer)
            INSERT INTO LOAN (CustomerID, ContainerID, IssueBusinessID, BorrowDateTime, DepositAmount, Status)
            VALUES (@cust, @cont, @biz, @borrow, @dep, 'open');
            SET @loan = SCOPE_IDENTITY();

            INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
            VALUES (@cust, @loan, @borrow, @dep, 'deposit charge', 'balance');

            IF @m = 2 AND @j = 5
            BEGIN
                -- C5: never returned -> lost, the deposit is kept
                UPDATE LOAN SET Status = 'lost' WHERE LoanID = @loan;
            END
            ELSE
            BEGIN
                SET @days = CASE WHEN @k % 9 = 4 THEN 15 + @k % 5 ELSE 1 + (@k * 7) % 12 END;
                SET @ret = DATEADD(HOUR, @days * 24 + (@k * 5) % 9, @borrow);
                IF @ret > DATEADD(HOUR, -2, GETDATE()) SET @ret = DATEADD(HOUR, -2, GETDATE());
                SET @cond = CASE WHEN @k % 11 = 6 THEN 'damaged' WHEN @k % 3 = 0 THEN 'dirty' ELSE 'clean' END;

                -- C4: full refund, or half if late or damaged
                SET @refund = CASE WHEN @cond = 'damaged' OR @ret > DATEADD(DAY, 14, @borrow)
                                   THEN @dep / 2 ELSE @dep END;

                -- return (RETURN_CONTAINER sends the container to washing)
                UPDATE LOAN
                SET Status = 'returned',
                    ReturnBusinessID = (SELECT ID FROM @B WHERE N = 1 + (@k * 3) % 4),
                    ReturnDateTime = @ret,
                    ReturnCondition = @cond,
                    RefundAmount = @refund
                WHERE LoanID = @loan;

                INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
                VALUES (@cust, @loan, @ret, @refund, 'refund', 'balance');

                -- C6: cleaning, then back to a business (recent returns are still in washing)
                IF @ret < DATEADD(DAY, -3, GETDATE())
                BEGIN
                    SET @cyc = (SELECT MAX(CycleNumber) FROM CLEANING_CYCLE WHERE ContainerID = @cont);

                    IF @k % 15 = 7
                    BEGIN
                        INSERT INTO CLEANING_CYCLE (ContainerID, CycleNumber, FacilityID, CycleDate, Temperature, Result)
                        VALUES (@cont, @cyc + 1, (SELECT ID FROM @F WHERE N = 1 + @k % 2),
                                CAST(DATEADD(DAY, 1, @ret) AS DATE), 58, 'failed');
                        SET @cyc += 1;
                    END;

                    INSERT INTO CLEANING_CYCLE (ContainerID, CycleNumber, FacilityID, CycleDate, Temperature, Result)
                    VALUES (@cont, @cyc + 1, (SELECT ID FROM @F WHERE N = 1 + @k % 2),
                            CAST(DATEADD(DAY, 2, @ret) AS DATE), 80 + @k % 10, 'passed');

                    UPDATE CONTAINER
                    SET Status = 'at business', BusinessID = (SELECT ID FROM @B WHERE N = 1 + (@k * 7) % 4)
                    WHERE ContainerID = @cont;
                END;
            END;

            SET @j += 1;
            SET @k += 1;
        END;

        SET @m += 1;
    END;

    -----------------------------------------------------------------
    -- loans that are open now (customer 1 has two of them)
    -----------------------------------------------------------------
    DECLARE @open TABLE (N INT PRIMARY KEY, CustN INT, HoursAgo INT);
    INSERT INTO @open VALUES (0, 1, 5), (1, 2, 30), (2, 3, 62), (3, 4, 95), (4, 5, 120), (5, 6, 150), (6, 1, 190);

    SET @i = 0;
    WHILE @i <= 6
    BEGIN
        SET @borrow = DATEADD(HOUR, -(SELECT HoursAgo FROM @open WHERE N = @i), GETDATE());
        SET @cust = (SELECT ID FROM @C WHERE N = (SELECT CustN FROM @open WHERE N = @i));

        SELECT TOP 1 @cont = ContainerID, @type = ContainerType, @biz = BusinessID
        FROM CONTAINER WHERE Status = 'at business'
        ORDER BY (ContainerID * 11 + @i * 5) % 23, ContainerID;
        SET @dep = CASE WHEN @type = 'food box' THEN 100 ELSE 50 END;

        IF (SELECT DepositBalance FROM CUSTOMER WHERE CustomerID = @cust) < @dep
            INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
            VALUES (@cust, NULL, DATEADD(HOUR, -1, @borrow), 200, 'top-up', 'card');

        INSERT INTO LOAN (CustomerID, ContainerID, IssueBusinessID, BorrowDateTime, DepositAmount, Status)
        VALUES (@cust, @cont, @biz, @borrow, @dep, 'open');
        SET @loan = SCOPE_IDENTITY();

        INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
        VALUES (@cust, @loan, @borrow, @dep, 'deposit charge', 'balance');

        SET @i += 1;
    END;

    -----------------------------------------------------------------
    -- two overdue loans (borrowed more than 14 days ago, customers 11 and 12)
    -----------------------------------------------------------------
    SET @i = 0;
    WHILE @i <= 1
    BEGIN
        SET @borrow = DATEADD(DAY, -(21 - @i * 4), GETDATE());
        SET @cust = (SELECT ID FROM @C WHERE N = 11 + @i);

        SELECT TOP 1 @cont = ContainerID, @type = ContainerType, @biz = BusinessID
        FROM CONTAINER WHERE Status = 'at business'
        ORDER BY ContainerID DESC;
        SET @dep = CASE WHEN @type = 'food box' THEN 100 ELSE 50 END;

        IF (SELECT DepositBalance FROM CUSTOMER WHERE CustomerID = @cust) < @dep
            INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
            VALUES (@cust, NULL, DATEADD(HOUR, -1, @borrow), 200, 'top-up', 'card');

        INSERT INTO LOAN (CustomerID, ContainerID, IssueBusinessID, BorrowDateTime, DepositAmount, Status)
        VALUES (@cust, @cont, @biz, @borrow, @dep, 'open');
        SET @loan = SCOPE_IDENTITY();

        INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
        VALUES (@cust, @loan, @borrow, @dep, 'deposit charge', 'balance');

        UPDATE LOAN SET Status = 'overdue' WHERE LoanID = @loan;

        SET @i += 1;
    END;

    -----------------------------------------------------------------
    -- application users (passwords are stored as SHA-256 hashes)
    -- demo passwords: admin -> admin123, staff users -> staff123
    -----------------------------------------------------------------
    INSERT INTO APP_USER (Username, PasswordHash, FullName, Role, BusinessID) VALUES
    ('admin',           CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'admin123'), 2), N'EcoLoop Admin', 'admin', NULL),
    ('greenbean.staff', CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Ali Vural',     'staff', (SELECT ID FROM @B WHERE N = 1)),
    ('canteen.staff',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Gizem Tan',     'staff', (SELECT ID FROM @B WHERE N = 3));

    COMMIT TRANSACTION;
    PRINT 'Sample data added.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- quick check
SELECT (SELECT COUNT(*) FROM PARTNER_BUSINESS)    AS Businesses,
       (SELECT COUNT(*) FROM CUSTOMER)            AS Customers,
       (SELECT COUNT(*) FROM CONTAINER)           AS Containers,
       (SELECT COUNT(*) FROM CLEANING_CYCLE)      AS CleaningCycles,
       (SELECT COUNT(*) FROM LOAN)                AS Loans,
       (SELECT COUNT(*) FROM DEPOSIT_TRANSACTION) AS Transactions,
       (SELECT COUNT(*) FROM APP_USER)            AS Users;
GO
