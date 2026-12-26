-- EcoLoop sample data (CMPE 232 Term Project, group Loopsters)
-- Run this file AFTER EcoLoop_Database.sql, on an EMPTY EcoLoopDB
-- (the IDs below start from 1).
-- The data covers July - December 2026. The order of the statements
-- follows our triggers:
--   1. businesses, washing facilities, customers
--   2. containers + CUP / FOOD_BOX rows (CUP_TYPE, FOOD_BOX_TYPE)
--   3. cleaning cycles, then containers go to the businesses (STOCK_RULE)
--   4. finished loans, then loans that are still open (BORROW_RULES)
--   5. lost and overdue loans (RETURN_CONTAINER)
--   6. deposit transactions (UPDATE_BALANCE calculates the balances)
--   7. application users

-- To start again with clean data (close the application first, run in SSMS):
--   USE master;
--   ALTER DATABASE EcoLoopDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
--   DROP DATABASE EcoLoopDB;
-- then run EcoLoop_Database.sql and this file again.

-- use our database for all the statements below
USE EcoLoopDB;
GO

-- 1. PARTNER BUSINESSES (BusinessID 1-10)
INSERT INTO PARTNER_BUSINESS (Name, Type, Address, District, ContactPhone, JoinDate) VALUES
(N'Green Bean Cafe', 'cafe', N'Tunalı Hilmi Cad. No:42', N'Çankaya', '03125550101', '2026-05-04'),
(N'Anadolu Lokantası', 'restaurant', N'Atatürk Bulvarı No:88', N'Kızılay', '03125550102', '2026-05-11'),
(N'Campus Canteen', 'canteen', N'Ziya Gökalp Cad. No:30', N'Kolej', '03125550103', '2026-05-18'),
(N'Bahçeli Coffee Corner', 'cafe', N'7. Cadde No:21', N'Bahçelievler', '03125550104', '2026-06-01'),
(N'Çayyolu Roastery', 'cafe', N'Park Caddesi No:14', N'Çayyolu', '03125550105', '2026-06-05'),
(N'Bilkent Bistro', 'restaurant', N'Üniversiteler Mah. 1597. Cad. No:9', N'Çankaya', '03125550106', '2026-06-08'),
(N'Engineering Faculty Canteen', 'canteen', N'TED Üniversitesi A Blok Zemin Kat', N'Kolej', '03125550107', '2026-06-12'),
(N'Tunalı Sofrası', 'restaurant', N'Bestekar Sok. No:55', N'Çankaya', '03125550108', '2026-06-15'),
(N'Ayrancı Espresso Lab', 'cafe', N'Hoşdere Cad. No:112', N'Çankaya', '03125550109', '2026-06-19'),
(N'Eryaman Tech Canteen', 'canteen', N'Dumlupınar 30 Ağustos Cad. No:18', N'Etimesgut', '03125550110', '2026-06-22');

-- WASHING FACILITIES (FacilityID 1-10)
INSERT INTO WASHING_FACILITY (Name, Address, DailyCapacity, HygieneCertificateNo) VALUES
(N'EcoWash Ostim', N'Ostim OSB 1234. Sok. No:5, Yenimahalle', 800, 'HYG-2026-0141'),
(N'CleanCycle Etimesgut', N'Etimesgut Sanayi Sitesi No:17', 500, 'HYG-2026-0287'),
(N'GreenSteam Sincan', N'Sincan OSB 4. Cad. No:22', 650, 'HYG-2026-0312'),
(N'PureLoop Çankaya', N'Balgat Ziyabey Cad. No:48', 450, 'HYG-2026-0355'),
(N'AquaSteril Yenimahalle', N'İvedik OSB 1468. Cad. No:31', 900, 'HYG-2026-0409'),
(N'FreshBox Gölbaşı', N'Gölbaşı Sanayi Bulvarı No:12', 550, 'HYG-2026-0442'),
(N'HygieneHub Mamak', N'Mamak Natoyolu Cad. No:76', 600, 'HYG-2026-0488'),
(N'ZeroWaste Wash Pursaklar', N'Pursaklar Protokol Yolu No:19', 700, 'HYG-2026-0521'),
(N'SafeRinse Keçiören', N'Keçiören Kızlarpınarı Cad. No:64', 480, 'HYG-2026-0564'),
(N'LoopSanitize Altındağ', N'Siteler Demirhendek Cad. No:95', 750, 'HYG-2026-0603');

-- CUSTOMERS (CustomerID 1-12)
INSERT INTO CUSTOMER (FirstName, LastName, Email, Phone, RegistrationDate) VALUES
(N'Ayşe', N'Yılmaz', 'ayse.yilmaz@example.com', '05551110001', '2026-05-20'),
(N'Mehmet', N'Demir', 'mehmet.demir@example.com', '05551110002', '2026-05-22'),
(N'Zeynep', N'Kaya', 'zeynep.kaya@example.com', '05551110003', '2026-05-24'),
(N'Can', N'Öztürk', 'can.ozturk@example.com', '05551110004', '2026-05-26'),
(N'Elif', N'Çelik', 'elif.celik@example.com', '05551110005', '2026-05-28'),
(N'Emre', N'Arslan', 'emre.arslan@example.com', '05551110006', '2026-05-30'),
(N'Selin', N'Doğan', 'selin.dogan@example.com', '05551110007', '2026-06-01'),
(N'Burak', N'Şahin', 'burak.sahin@example.com', '05551110008', '2026-06-03'),
(N'Deniz', N'Aydın', 'deniz.aydin@example.com', '05551110009', '2026-06-05'),
(N'Ece', N'Koç', 'ece.koc@example.com', '05551110010', '2026-06-07'),
(N'Kerem', N'Polat', 'kerem.polat@example.com', '05551110011', '2026-06-09'),
(N'İrem', N'Güneş', 'irem.gunes@example.com', '05551110012', '2026-06-11');
GO

-- 2. CONTAINERS (ContainerID 1-30)
-- A new container starts 'in washing': it must pass a cleaning cycle first (C1).
-- Container 30 is old and not used any more ('retired').
INSERT INTO CONTAINER (ContainerType, Material, Volume, PurchaseDate, Status) VALUES
('cup', 'Polypropylene', 400, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 500, '2026-05-25', 'in washing'),
('food box', 'Polypropylene', 1000, '2026-05-25', 'in washing'),
('cup', 'Stainless Steel', 400, '2026-05-25', 'in washing'),
('food box', 'Polypropylene', 1000, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 350, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 400, '2026-05-25', 'in washing'),
('food box', 'Glass', 750, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 350, '2026-05-25', 'in washing'),
('food box', 'Glass', 750, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 500, '2026-05-25', 'in washing'),
('cup', 'Stainless Steel', 350, '2026-05-25', 'in washing'),
('food box', 'Polypropylene', 1000, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 500, '2026-05-25', 'in washing'),
('food box', 'Polypropylene', 1000, '2026-05-25', 'in washing'),
('cup', 'Stainless Steel', 400, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 500, '2026-05-25', 'in washing'),
('food box', 'Glass', 750, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 400, '2026-05-25', 'in washing'),
('food box', 'Glass', 750, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 350, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 400, '2026-05-25', 'in washing'),
('food box', 'Polypropylene', 1000, '2026-05-25', 'in washing'),
('cup', 'Stainless Steel', 350, '2026-05-25', 'in washing'),
('food box', 'Polypropylene', 1000, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 500, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 350, '2026-05-25', 'in washing'),
('food box', 'Glass', 750, '2026-05-25', 'in washing'),
('cup', 'Polypropylene', 500, '2026-05-25', 'in washing'),
('food box', 'Glass', 750, '2026-05-25', 'retired');

-- CUP rows: only for the containers whose type is 'cup'
INSERT INTO CUP (ContainerID, HasLid) VALUES
(1, 1),
(2, 1),
(4, 1),
(6, 0),
(7, 1),
(9, 0),
(11, 1),
(12, 0),
(14, 1),
(16, 1),
(17, 1),
(19, 1),
(21, 0),
(22, 1),
(24, 0),
(26, 1),
(27, 0),
(29, 1);

-- FOOD_BOX rows: only for the containers whose type is 'food box'
INSERT INTO FOOD_BOX (ContainerID, CompartmentCount, IsMicrowaveSafe) VALUES
(3, 1, 0),
(5, 3, 0),
(8, 3, 1),
(10, 2, 1),
(13, 2, 0),
(15, 1, 0),
(18, 1, 1),
(20, 3, 1),
(23, 3, 0),
(25, 2, 0),
(28, 2, 1),
(30, 1, 1);
GO

-- 3. CLEANING CYCLES
-- Cycle 1 of every container is in June. The later cycles are the washing
-- after each return (C6). Container 28 failed its first cycle,
-- container 29 was never cleaned.
INSERT INTO CLEANING_CYCLE (ContainerID, CycleNumber, FacilityID, CycleDate, Temperature, Result) VALUES
(1, 1, 2, '2026-06-01', 83, 'passed'),
(2, 1, 1, '2026-06-01', 84, 'passed'),
(3, 1, 2, '2026-06-01', 85, 'passed'),
(4, 1, 1, '2026-06-01', 86, 'passed'),
(5, 1, 2, '2026-06-01', 87, 'passed'),
(6, 1, 1, '2026-06-01', 88, 'passed'),
(7, 1, 2, '2026-06-01', 89, 'passed'),
(8, 1, 1, '2026-06-01', 82, 'passed'),
(9, 1, 2, '2026-06-01', 83, 'passed'),
(10, 1, 1, '2026-06-01', 84, 'passed'),
(11, 1, 2, '2026-06-01', 85, 'passed'),
(12, 1, 1, '2026-06-01', 86, 'passed'),
(13, 1, 2, '2026-06-01', 87, 'passed'),
(14, 1, 1, '2026-06-01', 88, 'passed'),
(15, 1, 2, '2026-06-01', 89, 'passed'),
(16, 1, 1, '2026-06-01', 82, 'passed'),
(17, 1, 2, '2026-06-01', 83, 'passed'),
(18, 1, 1, '2026-06-01', 84, 'passed'),
(19, 1, 2, '2026-06-01', 85, 'passed'),
(20, 1, 1, '2026-06-01', 86, 'passed'),
(21, 1, 2, '2026-06-01', 87, 'passed'),
(22, 1, 1, '2026-06-01', 88, 'passed'),
(23, 1, 2, '2026-06-01', 89, 'passed'),
(24, 1, 1, '2026-06-01', 82, 'passed'),
(25, 1, 2, '2026-06-01', 83, 'passed'),
(26, 1, 1, '2026-06-01', 84, 'passed'),
(27, 1, 2, '2026-06-01', 85, 'passed'),
(28, 1, 1, '2026-06-01', 55, 'failed'),
(5, 2, 1, '2026-07-07', 80, 'passed'),
(13, 2, 1, '2026-07-14', 82, 'passed'),
(23, 2, 2, '2026-07-19', 81, 'passed'),
(10, 2, 2, '2026-07-28', 83, 'passed'),
(15, 2, 2, '2026-08-09', 85, 'passed'),
(25, 2, 1, '2026-08-11', 86, 'passed'),
(2, 2, 1, '2026-08-12', 84, 'passed'),
(8, 2, 2, '2026-08-12', 58, 'failed'),
(8, 3, 2, '2026-08-13', 87, 'passed'),
(2, 3, 1, '2026-08-22', 88, 'passed'),
(24, 2, 1, '2026-08-26', 80, 'passed'),
(5, 3, 2, '2026-08-29', 89, 'passed'),
(20, 2, 2, '2026-09-07', 81, 'passed'),
(21, 2, 1, '2026-09-10', 84, 'passed'),
(5, 4, 1, '2026-09-15', 82, 'passed'),
(19, 2, 1, '2026-09-20', 86, 'passed'),
(10, 3, 2, '2026-09-22', 85, 'passed'),
(15, 3, 2, '2026-09-23', 83, 'passed'),
(18, 2, 2, '2026-09-25', 87, 'passed'),
(25, 3, 2, '2026-09-25', 89, 'passed'),
(21, 3, 1, '2026-09-29', 88, 'passed'),
(27, 2, 1, '2026-10-08', 80, 'passed'),
(26, 2, 2, '2026-10-10', 81, 'passed'),
(22, 2, 2, '2026-10-19', 83, 'passed'),
(2, 4, 2, '2026-10-22', 85, 'passed'),
(15, 4, 1, '2026-10-22', 84, 'passed'),
(14, 2, 1, '2026-10-23', 58, 'failed'),
(14, 3, 1, '2026-10-24', 82, 'passed'),
(3, 2, 1, '2026-10-28', 86, 'passed'),
(24, 3, 2, '2026-10-30', 87, 'passed'),
(7, 2, 1, '2026-11-04', 88, 'passed'),
(23, 3, 2, '2026-11-04', 89, 'passed'),
(10, 4, 1, '2026-11-14', 80, 'passed'),
(9, 2, 1, '2026-11-19', 82, 'passed'),
(25, 4, 2, '2026-11-19', 83, 'passed'),
(7, 3, 2, '2026-11-25', 81, 'passed'),
(13, 3, 2, '2026-11-25', 85, 'passed'),
(17, 2, 2, '2026-11-25', 58, 'failed'),
(17, 3, 2, '2026-11-26', 87, 'passed'),
(22, 3, 1, '2026-11-26', 86, 'passed'),
(26, 3, 1, '2026-11-28', 84, 'passed'),
(23, 4, 1, '2026-12-05', 88, 'passed'),
(19, 3, 2, '2026-12-08', 89, 'passed'),
(21, 4, 1, '2026-12-09', 82, 'passed'),
(24, 4, 2, '2026-12-09', 81, 'passed');

-- The cleaned containers wait at a partner business.
-- STOCK_RULE checks that the last cycle of each one is 'passed'.
UPDATE CONTAINER SET Status = 'at business', BusinessID = 1
WHERE ContainerID IN (5, 17);
UPDATE CONTAINER SET Status = 'at business', BusinessID = 2
WHERE ContainerID IN (2, 6, 8, 13, 21, 23);
UPDATE CONTAINER SET Status = 'at business', BusinessID = 3
WHERE ContainerID IN (11, 14, 15, 19, 25, 27);
UPDATE CONTAINER SET Status = 'at business', BusinessID = 4
WHERE ContainerID IN (3, 4, 7, 9, 10, 12, 16, 18, 20, 22, 24, 26);
GO

-- 4. FINISHED LOANS (returned)
-- C4: full refund if returned in 14 days as clean or dirty,
--     half refund if returned late or damaged.
INSERT INTO LOAN (CustomerID, ContainerID, IssueBusinessID, BorrowDateTime, DepositAmount, Status,
                  ReturnBusinessID, ReturnDateTime, ReturnCondition, RefundAmount) VALUES
(1, 5, 1, '2026-07-02 10:10', 100.00, 'returned', 1, '2026-07-06 12:40', 'dirty', 100.00),
(6, 23, 3, '2026-07-06 10:20', 100.00, 'returned', 1, '2026-07-18 11:50', 'clean', 100.00),
(11, 13, 1, '2026-07-12 11:30', 100.00, 'returned', 3, '2026-07-13 14:30', 'clean', 100.00),
(4, 10, 2, '2026-07-17 17:00', 100.00, 'returned', 3, '2026-07-27 21:45', 'dirty', 100.00),
(9, 2, 2, '2026-07-23 13:20', 50.00, 'returned', 3, '2026-08-11 17:35', 'clean', 25.00),
(2, 15, 3, '2026-08-02 10:10', 100.00, 'returned', 4, '2026-08-08 10:25', 'clean', 100.00),
(7, 25, 1, '2026-08-05 16:30', 100.00, 'returned', 2, '2026-08-10 18:15', 'damaged', 50.00),
(12, 8, 4, '2026-08-08 18:30', 100.00, 'returned', 2, '2026-08-11 01:15', 'clean', 100.00),
(5, 2, 3, '2026-08-13 18:00', 50.00, 'returned', 1, '2026-08-21 00:00', 'clean', 50.00),
(10, 5, 4, '2026-08-17 10:20', 100.00, 'returned', 3, '2026-08-28 14:50', 'dirty', 100.00),
(3, 24, 4, '2026-08-20 09:30', 50.00, 'returned', 3, '2026-08-25 10:30', 'clean', 50.00),
(8, 20, 4, '2026-08-25 15:10', 100.00, 'returned', 2, '2026-09-06 20:40', 'clean', 100.00),
(1, 5, 4, '2026-09-02 13:00', 100.00, 'returned', 3, '2026-09-14 16:15', 'dirty', 100.00),
(6, 15, 3, '2026-09-04 11:00', 100.00, 'returned', 1, '2026-09-22 17:30', 'clean', 50.00),
(11, 21, 1, '2026-09-08 09:00', 50.00, 'returned', 3, '2026-09-09 14:45', 'clean', 50.00),
(4, 10, 1, '2026-09-11 14:10', 100.00, 'returned', 2, '2026-09-21 18:10', 'dirty', 100.00),
(9, 19, 3, '2026-09-13 12:00', 50.00, 'returned', 2, '2026-09-19 14:30', 'clean', 50.00),
(2, 18, 2, '2026-09-17 14:00', 100.00, 'returned', 3, '2026-09-24 20:00', 'damaged', 50.00),
(7, 21, 2, '2026-09-20 10:50', 50.00, 'returned', 1, '2026-09-28 16:20', 'dirty', 50.00),
(12, 25, 2, '2026-09-23 14:30', 100.00, 'returned', 1, '2026-09-24 21:00', 'clean', 100.00),
(5, 27, 3, '2026-09-26 13:30', 50.00, 'returned', 3, '2026-10-07 15:45', 'clean', 50.00),
(10, 26, 2, '2026-10-01 12:30', 50.00, 'returned', 4, '2026-10-09 16:00', 'dirty', 50.00),
(3, 14, 2, '2026-10-04 10:00', 50.00, 'returned', 3, '2026-10-22 12:45', 'clean', 25.00),
(8, 22, 2, '2026-10-07 13:30', 50.00, 'returned', 2, '2026-10-18 19:30', 'clean', 50.00),
(1, 15, 4, '2026-10-12 10:00', 100.00, 'returned', 2, '2026-10-21 13:00', 'dirty', 100.00),
(6, 2, 4, '2026-10-15 18:10', 50.00, 'returned', 3, '2026-10-21 19:10', 'clean', 50.00),
(11, 3, 3, '2026-10-18 12:50', 100.00, 'returned', 1, '2026-10-27 15:20', 'clean', 100.00),
(4, 24, 4, '2026-10-22 11:30', 50.00, 'returned', 4, '2026-10-29 17:15', 'dirty', 50.00),
(9, 7, 3, '2026-10-24 13:40', 50.00, 'returned', 1, '2026-11-03 15:10', 'damaged', 25.00),
(2, 23, 1, '2026-11-02 14:20', 100.00, 'returned', 4, '2026-11-03 20:35', 'clean', 100.00),
(7, 10, 2, '2026-11-03 12:10', 100.00, 'returned', 4, '2026-11-13 16:25', 'dirty', 100.00),
(12, 7, 4, '2026-11-07 15:30', 50.00, 'returned', 3, '2026-11-24 16:45', 'clean', 25.00),
(5, 9, 1, '2026-11-10 18:00', 50.00, 'returned', 1, '2026-11-18 00:45', 'clean', 50.00),
(10, 25, 4, '2026-11-12 14:20', 100.00, 'returned', 2, '2026-11-18 18:20', 'dirty', 100.00),
(3, 26, 2, '2026-11-15 18:30', 50.00, 'returned', 4, '2026-11-27 23:45', 'clean', 50.00),
(8, 13, 3, '2026-11-17 09:30', 100.00, 'returned', 1, '2026-11-24 12:00', 'clean', 100.00),
(1, 22, 1, '2026-11-19 09:50', 50.00, 'returned', 1, '2026-11-25 13:35', 'dirty', 50.00),
(6, 17, 1, '2026-11-22 09:10', 50.00, 'returned', 1, '2026-11-24 11:55', 'clean', 50.00),
(4, 23, 3, '2026-11-26 18:20', 100.00, 'returned', 2, '2026-12-04 21:20', 'clean', 100.00),
(4, 19, 1, '2026-12-02 15:10', 50.00, 'returned', 2, '2026-12-07 20:40', 'damaged', 25.00),
(9, 1, 1, '2026-12-03 14:00', 50.00, 'returned', 1, '2026-12-16 18:00', 'clean', 50.00),
(2, 24, 2, '2026-12-04 10:20', 50.00, 'returned', 4, '2026-12-08 16:20', 'clean', 50.00),
(7, 21, 3, '2026-12-07 18:50', 50.00, 'returned', 1, '2026-12-08 22:05', 'dirty', 50.00);

-- LOANS THAT WERE NOT RETURNED
-- They are inserted as 'open'. BORROW_RULES checks C1 and C3 and
-- moves each container to the customer ('with customer').
INSERT INTO LOAN (CustomerID, ContainerID, IssueBusinessID, BorrowDateTime, DepositAmount, Status) VALUES
(9, 11, 3, '2026-09-08 13:20', 50.00, 'open'),
(11, 27, 3, '2026-11-24 12:40', 50.00, 'open'),
(12, 7, 4, '2026-11-28 17:10', 50.00, 'open'),
(1, 25, 3, '2026-12-09 10:15', 100.00, 'open'),
(2, 15, 3, '2026-12-10 11:15', 100.00, 'open'),
(3, 17, 1, '2026-12-11 12:15', 50.00, 'open'),
(4, 2, 2, '2026-12-12 13:15', 50.00, 'open'),
(5, 6, 2, '2026-12-14 14:15', 50.00, 'open'),
(6, 4, 4, '2026-12-15 15:15', 50.00, 'open'),
(7, 16, 4, '2026-12-16 16:15', 50.00, 'open');
GO

-- 5. C5: a loan not returned 30 days after its due date (14 + 30 = 44 days) is lost.
-- RETURN_CONTAINER changes the container status to 'lost'.
UPDATE LOAN SET Status = 'lost'
WHERE Status = 'open' AND BorrowDateTime < DATEADD(DAY, -44, GETDATE());

-- C4: an open loan after its due date (14 days) is overdue.
UPDATE LOAN SET Status = 'overdue'
WHERE Status = 'open' AND BorrowDateTime < DATEADD(DAY, -14, GETDATE());
GO

-- 6. DEPOSIT TRANSACTIONS
-- Top-ups (paid by card or cash, no loan)
INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod) VALUES
(1, NULL, '2026-06-15 11:00', 300.00, 'top-up', 'card'),
(2, NULL, '2026-06-15 12:00', 300.00, 'top-up', 'card'),
(3, NULL, '2026-06-15 13:00', 300.00, 'top-up', 'cash'),
(4, NULL, '2026-06-15 14:00', 300.00, 'top-up', 'card'),
(5, NULL, '2026-06-15 15:00', 300.00, 'top-up', 'card'),
(6, NULL, '2026-06-15 16:00', 300.00, 'top-up', 'cash'),
(7, NULL, '2026-06-15 17:00', 300.00, 'top-up', 'card'),
(8, NULL, '2026-06-15 18:00', 300.00, 'top-up', 'card'),
(9, NULL, '2026-06-15 19:00', 300.00, 'top-up', 'cash'),
(10, NULL, '2026-06-15 20:00', 300.00, 'top-up', 'card'),
(11, NULL, '2026-06-15 21:00', 300.00, 'top-up', 'card'),
(12, NULL, '2026-06-15 22:00', 300.00, 'top-up', 'cash');

-- A deposit charge for every loan and a refund for every returned loan.
-- The values come from the LOAN table, so we do not type them again.
INSERT INTO DEPOSIT_TRANSACTION (CustomerID, LoanID, TransactionDateTime, Amount, Type, PaymentMethod)
SELECT CustomerID, LoanID, BorrowDateTime, DepositAmount, 'deposit charge', 'balance'
FROM LOAN
UNION ALL
SELECT CustomerID, LoanID, ReturnDateTime, RefundAmount, 'refund', 'balance'
FROM LOAN
WHERE Status = 'returned';
GO

-- 7. APPLICATION USERS (UserID 1-10)
-- Passwords are saved only as a SHA-256 hash (demo passwords: admin123, staff123).
INSERT INTO APP_USER (Username, PasswordHash, FullName, Role, BusinessID) VALUES
('admin',           CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'admin123'), 2), N'EcoLoop Admin',   'admin', NULL),
('greenbean.staff', CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Ali Vural',       'staff', 1),
('canteen.staff',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Gizem Tan',       'staff', 3),
('ops.admin',       CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'admin123'), 2), N'Mert Karaca',     'admin', NULL),
('anadolu.staff',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Selma Kılıç',     'staff', 2),
('bahceli.staff',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Oğuzhan Eren',    'staff', 4),
('cayyolu.staff',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Buse Aksoy',      'staff', 5),
('bilkent.staff',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Kaan Yalçın',     'staff', 6),
('engcanteen.staff',CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Derya Kurt',      'staff', 7),
('tunali.staff',    CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', 'staff123'), 2), N'Emirhan Öz',      'staff', 8);
GO

-- quick check
SELECT Status, COUNT(*) AS Loans FROM LOAN GROUP BY Status;
SELECT Status, COUNT(*) AS Containers FROM CONTAINER GROUP BY Status;
SELECT CustomerID, FirstName, DepositBalance FROM CUSTOMER;
GO
