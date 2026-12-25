-- EcoLoop database (CMPE 232 Term Project, group Loopsters)
-- MS SQL Server. Run in SSMS: tables -> indexes -> views -> triggers.

-- create the database and start using it
CREATE DATABASE EcoLoopDB;
GO
USE EcoLoopDB;
GO

---------------------------------------------------------------------
-- 1. TABLES
---------------------------------------------------------------------

-- CUSTOMER: a person who borrows containers. Email is unique.
-- DepositBalance is not typed by anyone: the UPDATE_BALANCE trigger calculates it.
CREATE TABLE CUSTOMER
( CustomerID        INT IDENTITY(1,1) NOT NULL,
  FirstName         NVARCHAR(50)      NOT NULL,
  LastName          NVARCHAR(50)      NOT NULL,
  Email             VARCHAR(100)      NOT NULL,
  Phone             VARCHAR(20)       NOT NULL,
  RegistrationDate  DATE              NOT NULL DEFAULT GETDATE(),
  DepositBalance    DECIMAL(10,2)     NOT NULL DEFAULT 0,
  ModifiedAt        DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (CustomerID),
  UNIQUE (Email) );
GO

-- PARTNER_BUSINESS: a cafe, restaurant or canteen that lends containers and takes them back.
CREATE TABLE PARTNER_BUSINESS
( BusinessID    INT IDENTITY(1,1) NOT NULL,
  Name          NVARCHAR(100)     NOT NULL,
  Type          VARCHAR(20)       NOT NULL
                CHECK (Type IN ('cafe', 'restaurant', 'canteen')),
  Address       NVARCHAR(200)     NOT NULL,
  District      NVARCHAR(50)      NOT NULL,
  ContactPhone  VARCHAR(20)       NOT NULL,
  JoinDate      DATE              NOT NULL DEFAULT GETDATE(),
  ModifiedAt    DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (BusinessID) );
GO

-- WASHING_FACILITY: a place that washes the returned containers.
CREATE TABLE WASHING_FACILITY
( FacilityID            INT IDENTITY(1,1) NOT NULL,
  Name                  NVARCHAR(100)     NOT NULL,
  Address               NVARCHAR(200)     NOT NULL,
  DailyCapacity         INT               NOT NULL CHECK (DailyCapacity > 0),
  HygieneCertificateNo  VARCHAR(30)       NOT NULL,
  ModifiedAt            DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (FacilityID),
  UNIQUE (HygieneCertificateNo) );
GO

-- CONTAINER: superclass of CUP and FOOD_BOX (the common columns).
-- BusinessID is filled only while the container waits at a business (last CHECK).
-- This foreign key has no CASCADE: the application takes the containers out of
-- a business before the business is deleted (C8).
CREATE TABLE CONTAINER
( ContainerID    INT IDENTITY(1,1) NOT NULL,
  ContainerType  VARCHAR(10)       NOT NULL CHECK (ContainerType IN ('cup', 'food box')),
  Material       VARCHAR(30)       NOT NULL,
  Volume         INT               NOT NULL CHECK (Volume > 0),
  PurchaseDate   DATE              NOT NULL,
  Status         VARCHAR(15)       NOT NULL DEFAULT 'in washing'
                 CHECK (Status IN ('at business', 'with customer', 'in washing',
                                   'lost', 'retired')),
  BusinessID     INT               NULL,
  ModifiedAt     DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (ContainerID),
  FOREIGN KEY (BusinessID) REFERENCES PARTNER_BUSINESS(BusinessID),
  CHECK ((Status = 'at business' AND BusinessID IS NOT NULL)
      OR (Status <> 'at business' AND BusinessID IS NULL)) );
GO

-- CUP: subclass of CONTAINER. Its primary key is also the foreign key to CONTAINER.
CREATE TABLE CUP
( ContainerID  INT       NOT NULL,
  HasLid       BIT       NOT NULL DEFAULT 1,
  ModifiedAt   DATETIME  NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (ContainerID),
  FOREIGN KEY (ContainerID) REFERENCES CONTAINER(ContainerID) ON DELETE CASCADE );
GO

-- FOOD_BOX: subclass of CONTAINER. Its primary key is also the foreign key to CONTAINER.
CREATE TABLE FOOD_BOX
( ContainerID       INT       NOT NULL,
  CompartmentCount  INT       NOT NULL DEFAULT 1 CHECK (CompartmentCount >= 1),
  IsMicrowaveSafe   BIT       NOT NULL DEFAULT 0,
  ModifiedAt        DATETIME  NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (ContainerID),
  FOREIGN KEY (ContainerID) REFERENCES CONTAINER(ContainerID) ON DELETE CASCADE );
GO

-- LOAN: one borrowing of one container by one customer.
-- The return columns stay NULL until the loan is returned (last CHECK).
-- The two foreign keys to PARTNER_BUSINESS have no CASCADE (SQL Server does not
-- allow two cascade paths); the application deletes these loans itself (C8).
CREATE TABLE LOAN
( LoanID            INT IDENTITY(1,1) NOT NULL,
  CustomerID        INT               NOT NULL,
  ContainerID       INT               NOT NULL,
  IssueBusinessID   INT               NOT NULL,
  BorrowDateTime    DATETIME          NOT NULL DEFAULT GETDATE(),
  DepositAmount     DECIMAL(10,2)     NOT NULL CHECK (DepositAmount > 0),
  Status            VARCHAR(10)       NOT NULL DEFAULT 'open'
                    CHECK (Status IN ('open', 'returned', 'overdue', 'lost')),
  ReturnBusinessID  INT               NULL,
  ReturnDateTime    DATETIME          NULL,
  ReturnCondition   VARCHAR(10)       NULL
                    CHECK (ReturnCondition IN ('clean', 'dirty', 'damaged')),
  RefundAmount      DECIMAL(10,2)     NULL,
  ModifiedAt        DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (LoanID),
  FOREIGN KEY (CustomerID)       REFERENCES CUSTOMER(CustomerID) ON DELETE CASCADE,
  FOREIGN KEY (ContainerID)      REFERENCES CONTAINER(ContainerID) ON DELETE CASCADE,
  FOREIGN KEY (IssueBusinessID)  REFERENCES PARTNER_BUSINESS(BusinessID),
  FOREIGN KEY (ReturnBusinessID) REFERENCES PARTNER_BUSINESS(BusinessID),
  CHECK (ReturnDateTime >= BorrowDateTime),
  CHECK (RefundAmount >= 0 AND RefundAmount <= DepositAmount),
  CHECK (Status <> 'returned'
         OR (ReturnBusinessID IS NOT NULL AND ReturnDateTime IS NOT NULL
             AND ReturnCondition IS NOT NULL AND RefundAmount IS NOT NULL)) );
GO

-- DEPOSIT_TRANSACTION: money of a customer: top-up, deposit charge or refund.
-- A top-up has no loan; a charge or a refund must have a loan (last CHECK).
-- CustomerID has no CASCADE (it would be a second cascade path, through LOAN);
-- the application deletes the transactions of a customer itself (C8).
CREATE TABLE DEPOSIT_TRANSACTION
( TransactionID        INT IDENTITY(1,1) NOT NULL,
  CustomerID           INT               NOT NULL,
  LoanID               INT               NULL,
  TransactionDateTime  DATETIME          NOT NULL DEFAULT GETDATE(),
  Amount               DECIMAL(10,2)     NOT NULL CHECK (Amount > 0),
  Type                 VARCHAR(15)       NOT NULL
                       CHECK (Type IN ('top-up', 'deposit charge', 'refund')),
  PaymentMethod        VARCHAR(10)       NOT NULL
                       CHECK (PaymentMethod IN ('card', 'cash', 'balance')),
  ModifiedAt           DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (TransactionID),
  FOREIGN KEY (CustomerID) REFERENCES CUSTOMER(CustomerID),
  FOREIGN KEY (LoanID)     REFERENCES LOAN(LoanID) ON DELETE CASCADE,
  CHECK ((Type = 'top-up' AND LoanID IS NULL)
      OR (Type <> 'top-up' AND LoanID IS NOT NULL)) );
GO

-- CLEANING_CYCLE: one washing of a container at a facility (weak entity, owner CONTAINER).
-- CycleNumber is 1, 2, 3 ... for each container, so (ContainerID, CycleNumber) is unique.
CREATE TABLE CLEANING_CYCLE
( CycleID      INT IDENTITY(1,1) NOT NULL,
  ContainerID  INT               NOT NULL,
  CycleNumber  INT               NOT NULL CHECK (CycleNumber >= 1),
  FacilityID   INT               NOT NULL,
  CycleDate    DATE              NOT NULL DEFAULT GETDATE(),
  Temperature  INT               NOT NULL CHECK (Temperature BETWEEN 0 AND 100),
  Result       VARCHAR(10)       NOT NULL CHECK (Result IN ('passed', 'failed')),
  ModifiedAt   DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (CycleID),
  UNIQUE (ContainerID, CycleNumber),
  FOREIGN KEY (ContainerID) REFERENCES CONTAINER(ContainerID) ON DELETE CASCADE,
  FOREIGN KEY (FacilityID)  REFERENCES WASHING_FACILITY(FacilityID) ON DELETE CASCADE );
GO

-- APP_USER: a user of the application. Only the hash of the password is stored.
-- An admin has no business, a staff member has one (last CHECK).
CREATE TABLE APP_USER
( UserID        INT IDENTITY(1,1) NOT NULL,
  Username      VARCHAR(30)       NOT NULL,
  PasswordHash  VARCHAR(256)      NOT NULL,
  FullName      NVARCHAR(100)     NOT NULL,
  Role          VARCHAR(10)       NOT NULL CHECK (Role IN ('admin', 'staff')),
  BusinessID    INT               NULL,
  IsActive      BIT               NOT NULL DEFAULT 1,
  ModifiedAt    DATETIME          NOT NULL DEFAULT GETDATE(),
  PRIMARY KEY (UserID),
  UNIQUE (Username),
  FOREIGN KEY (BusinessID) REFERENCES PARTNER_BUSINESS(BusinessID) ON DELETE CASCADE,
  CHECK ((Role = 'admin' AND BusinessID IS NULL)
      OR (Role = 'staff' AND BusinessID IS NOT NULL)) );
GO

---------------------------------------------------------------------
-- 2. INDEXES
-- PRIMARY KEY and UNIQUE already make an index. SQL Server does not
-- make one for a foreign key, so we add them for the columns we join on.
---------------------------------------------------------------------

CREATE INDEX IDX_LOAN_CUSTOMER        ON LOAN(CustomerID);
CREATE INDEX IDX_LOAN_CONTAINER       ON LOAN(ContainerID);
CREATE INDEX IDX_LOAN_ISSUE           ON LOAN(IssueBusinessID);
CREATE INDEX IDX_LOAN_RETURN          ON LOAN(ReturnBusinessID);
CREATE INDEX IDX_LOAN_DATE            ON LOAN(BorrowDateTime);
CREATE INDEX IDX_CONTAINER_BUSINESS   ON CONTAINER(BusinessID);
CREATE INDEX IDX_TRANSACTION_CUSTOMER ON DEPOSIT_TRANSACTION(CustomerID);
CREATE INDEX IDX_TRANSACTION_LOAN     ON DEPOSIT_TRANSACTION(LoanID);
CREATE INDEX IDX_CYCLE_FACILITY       ON CLEANING_CYCLE(FacilityID);
GO

---------------------------------------------------------------------
-- 3. VIEWS
---------------------------------------------------------------------

-- AvailableStock of every partner business (derived attribute, C7)
CREATE VIEW BUSINESS_STOCK (BusinessID, BusinessName, AvailableStock) AS
SELECT B.BusinessID, B.Name, COUNT(C.ContainerID)
FROM PARTNER_BUSINESS AS B
LEFT OUTER JOIN CONTAINER AS C
     ON C.BusinessID = B.BusinessID AND C.Status = 'at business'
GROUP BY B.BusinessID, B.Name;
GO

-- UseCount of every container (derived attribute)
CREATE VIEW CONTAINER_USE (ContainerID, ContainerType, Status, UseCount) AS
SELECT C.ContainerID, C.ContainerType, C.Status, COUNT(L.LoanID)
FROM CONTAINER AS C
LEFT OUTER JOIN LOAN AS L ON L.ContainerID = C.ContainerID
GROUP BY C.ContainerID, C.ContainerType, C.Status;
GO

-- open loans whose due date (borrow date + 14 days, C4) has passed.
-- DaysLate > 30 means the loan should be marked as lost (C5).
CREATE VIEW OVERDUE_LOANS (LoanID, CustomerID, FirstName, LastName, Phone,
                           ContainerID, BorrowDateTime, DueDate, DaysLate) AS
SELECT L.LoanID, L.CustomerID, CU.FirstName, CU.LastName, CU.Phone,
       L.ContainerID, L.BorrowDateTime, DATEADD(DAY, 14, L.BorrowDateTime),
       DATEDIFF(DAY, DATEADD(DAY, 14, L.BorrowDateTime), GETDATE())
FROM LOAN AS L
JOIN CUSTOMER AS CU ON CU.CustomerID = L.CustomerID
WHERE L.Status IN ('open', 'overdue')
  AND DATEADD(DAY, 14, L.BorrowDateTime) < GETDATE();
GO

-- monthly numbers (F1): loans, returns, losses and deposits of each month.
-- The home page of the application calculates its monthly numbers with LINQ.
CREATE VIEW MONTHLY_STATS (LoanYear, LoanMonth, Loans, Returned, Lost,
                           AvgLoanDays, DepositsCharged, DepositsRefunded) AS
SELECT YEAR(BorrowDateTime), MONTH(BorrowDateTime), COUNT(*),
       SUM(CASE WHEN Status = 'returned' THEN 1 ELSE 0 END),
       SUM(CASE WHEN Status = 'lost' THEN 1 ELSE 0 END),
       AVG(CASE WHEN Status = 'returned'
                THEN DATEDIFF(DAY, BorrowDateTime, ReturnDateTime) END),
       SUM(DepositAmount),
       SUM(ISNULL(RefundAmount, 0))
FROM LOAN
GROUP BY YEAR(BorrowDateTime), MONTH(BorrowDateTime);
GO

---------------------------------------------------------------------
-- 4. TRIGGERS
-- SQL Server keeps the new rows in the table "inserted" and the old
-- rows in "deleted" (NEW and OLD in the course notes).
-- THROW stops the statement and rolls the transaction back.
---------------------------------------------------------------------

-- ModifiedAt is updated automatically (R10).
-- The same trigger is created for every table below.
CREATE TRIGGER CUSTOMER_MODIFIED ON CUSTOMER
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE CUSTOMER SET ModifiedAt = GETDATE()
    WHERE CustomerID IN (SELECT CustomerID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for PARTNER_BUSINESS
CREATE TRIGGER BUSINESS_MODIFIED ON PARTNER_BUSINESS
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE PARTNER_BUSINESS SET ModifiedAt = GETDATE()
    WHERE BusinessID IN (SELECT BusinessID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for WASHING_FACILITY
CREATE TRIGGER FACILITY_MODIFIED ON WASHING_FACILITY
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE WASHING_FACILITY SET ModifiedAt = GETDATE()
    WHERE FacilityID IN (SELECT FacilityID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for CONTAINER
CREATE TRIGGER CONTAINER_MODIFIED ON CONTAINER
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE CONTAINER SET ModifiedAt = GETDATE()
    WHERE ContainerID IN (SELECT ContainerID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for CUP
CREATE TRIGGER CUP_MODIFIED ON CUP
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE CUP SET ModifiedAt = GETDATE()
    WHERE ContainerID IN (SELECT ContainerID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for FOOD_BOX
CREATE TRIGGER FOOD_BOX_MODIFIED ON FOOD_BOX
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE FOOD_BOX SET ModifiedAt = GETDATE()
    WHERE ContainerID IN (SELECT ContainerID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for LOAN
CREATE TRIGGER LOAN_MODIFIED ON LOAN
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE LOAN SET ModifiedAt = GETDATE()
    WHERE LoanID IN (SELECT LoanID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for DEPOSIT_TRANSACTION
CREATE TRIGGER TRANSACTION_MODIFIED ON DEPOSIT_TRANSACTION
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE DEPOSIT_TRANSACTION SET ModifiedAt = GETDATE()
    WHERE TransactionID IN (SELECT TransactionID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for CLEANING_CYCLE
CREATE TRIGGER CYCLE_MODIFIED ON CLEANING_CYCLE
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE CLEANING_CYCLE SET ModifiedAt = GETDATE()
    WHERE CycleID IN (SELECT CycleID FROM inserted);
END;
GO

-- the same ModifiedAt trigger for APP_USER
CREATE TRIGGER USER_MODIFIED ON APP_USER
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE APP_USER SET ModifiedAt = GETDATE()
    WHERE UserID IN (SELECT UserID FROM inserted);
END;
GO

-- CUP and FOOD_BOX rows must match ContainerType (disjoint specialization)
CREATE TRIGGER CUP_TYPE ON CUP
AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT * FROM inserted AS I
               JOIN CONTAINER AS C ON C.ContainerID = I.ContainerID
               WHERE C.ContainerType <> 'cup')
        THROW 50001, 'This container is not a cup.', 1;
END;
GO

-- the same check for FOOD_BOX: its container must be a food box
CREATE TRIGGER FOOD_BOX_TYPE ON FOOD_BOX
AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT * FROM inserted AS I
               JOIN CONTAINER AS C ON C.ContainerID = I.ContainerID
               WHERE C.ContainerType <> 'food box')
        THROW 50002, 'This container is not a food box.', 1;
END;
GO

-- C6: a container can be put back to a business ('at business') only if
-- its last cleaning cycle has passed.
CREATE TRIGGER STOCK_RULE ON CONTAINER
AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT * FROM inserted AS I
               WHERE I.Status = 'at business'
                 AND NOT EXISTS
                     (SELECT * FROM CLEANING_CYCLE AS CC
                      WHERE CC.ContainerID = I.ContainerID AND CC.Result = 'passed'
                        AND CC.CycleNumber = (SELECT MAX(CycleNumber) FROM CLEANING_CYCLE
                                              WHERE ContainerID = I.ContainerID)))
        THROW 50003, 'The container must pass a cleaning cycle first (C6).', 1;
END;
GO

-- Borrowing (F5): rules C1 and C3 are checked for a new open loan,
-- then the container leaves the stock of the business.
CREATE TRIGGER BORROW_RULES ON LOAN
AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;

    -- C1: the container must be waiting at the issuing business
    -- (so it is clean and not in another open loan)
    IF EXISTS (SELECT * FROM inserted AS I
               JOIN CONTAINER AS C ON C.ContainerID = I.ContainerID
               WHERE I.Status = 'open'
                 AND (C.Status <> 'at business' OR C.BusinessID <> I.IssueBusinessID))
        THROW 50004, 'This container cannot be lent now (C1).', 1;

    -- C3: at most 3 open loans per customer
    IF EXISTS (SELECT * FROM inserted AS I
               WHERE I.Status = 'open'
                 AND (SELECT COUNT(*) FROM LOAN AS L
                      WHERE L.CustomerID = I.CustomerID
                        AND L.Status IN ('open', 'overdue')) > 3)
        THROW 50005, 'A customer can have at most 3 open loans (C3).', 1;

    -- C3: no new loan while another loan is overdue
    IF EXISTS (SELECT * FROM inserted AS I
               JOIN LOAN AS L ON L.CustomerID = I.CustomerID AND L.LoanID <> I.LoanID
               WHERE I.Status = 'open'
                 AND (L.Status = 'overdue'
                      OR (L.Status = 'open'
                          AND DATEADD(DAY, 14, L.BorrowDateTime) < GETDATE())))
        THROW 50006, 'This customer has an overdue loan (C3).', 1;

    -- the rules are OK: the container goes to the customer
    UPDATE CONTAINER SET Status = 'with customer', BusinessID = NULL
    WHERE ContainerID IN (SELECT ContainerID FROM inserted WHERE Status = 'open');
END;
GO

-- Return (F6) and loss (C5): the container status follows the loan.
CREATE TRIGGER RETURN_CONTAINER ON LOAN
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;

    -- returned: the container goes to washing (C6)
    UPDATE CONTAINER SET Status = 'in washing', BusinessID = NULL
    WHERE ContainerID IN (SELECT I.ContainerID
                          FROM inserted AS I JOIN deleted AS D ON D.LoanID = I.LoanID
                          WHERE I.Status = 'returned' AND D.Status <> 'returned');

    -- lost: the container is marked as lost (C5)
    UPDATE CONTAINER SET Status = 'lost', BusinessID = NULL
    WHERE ContainerID IN (SELECT I.ContainerID
                          FROM inserted AS I JOIN deleted AS D ON D.LoanID = I.LoanID
                          WHERE I.Status = 'lost' AND D.Status <> 'lost');
END;
GO

-- Deposit balance (F9): after every change in DEPOSIT_TRANSACTION the
-- balance of the customer is calculated again from the transactions.
-- A deposit charge cannot make the balance negative (C2).
CREATE TRIGGER UPDATE_BALANCE ON DEPOSIT_TRANSACTION
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;

    -- a charge or refund must have the same customer as its loan
    IF EXISTS (SELECT * FROM inserted AS I
               JOIN LOAN AS L ON L.LoanID = I.LoanID
               WHERE I.CustomerID <> L.CustomerID)
        THROW 50007, 'The customer is not the customer of this loan.', 1;

    -- balance = top-ups and refunds minus deposit charges,
    -- calculated again for the customers of the changed rows
    UPDATE CUSTOMER
    SET DepositBalance =
        (SELECT ISNULL(SUM(CASE WHEN T.Type = 'deposit charge' THEN -T.Amount
                                ELSE T.Amount END), 0)
         FROM DEPOSIT_TRANSACTION AS T
         WHERE T.CustomerID = CUSTOMER.CustomerID)
    WHERE CustomerID IN (SELECT CustomerID FROM inserted
                         UNION
                         SELECT CustomerID FROM deleted);

    -- C2: a deposit charge cannot make the balance negative
    IF EXISTS (SELECT * FROM inserted AS I
               JOIN CUSTOMER AS C ON C.CustomerID = I.CustomerID
               WHERE I.Type = 'deposit charge' AND C.DepositBalance < 0)
        THROW 50008, 'Not enough deposit balance (C2).', 1;
END;
GO

---------------------------------------------------------------------
-- 5. PRESET QUERIES (F10). The application runs them with LINQ;
--    these are the same queries in SQL.
---------------------------------------------------------------------

-- P1: customers who have an overdue loan
SELECT C.CustomerID, C.FirstName, C.LastName, C.Phone
FROM CUSTOMER AS C
WHERE EXISTS (SELECT * FROM OVERDUE_LOANS AS O
              WHERE O.CustomerID = C.CustomerID);

-- P2: businesses that had no returns in the last month
SELECT B.BusinessID, B.Name
FROM PARTNER_BUSINESS AS B
WHERE NOT EXISTS (SELECT * FROM LOAN AS L
                  WHERE L.ReturnBusinessID = B.BusinessID
                    AND L.ReturnDateTime >= DATEADD(MONTH, -1, GETDATE()));

-- P3: containers that were never cleaned
SELECT C.ContainerID, C.ContainerType, C.Status
FROM CONTAINER AS C
WHERE NOT EXISTS (SELECT * FROM CLEANING_CYCLE AS CC
                  WHERE CC.ContainerID = C.ContainerID);

-- P4: stock of each business
SELECT BusinessName, AvailableStock
FROM BUSINESS_STOCK
ORDER BY AvailableStock DESC;

-- P5: deposit money the operator is holding now
SELECT COUNT(*) AS OpenLoans, SUM(DepositAmount) AS DepositsHeld
FROM LOAN
WHERE Status IN ('open', 'overdue');
