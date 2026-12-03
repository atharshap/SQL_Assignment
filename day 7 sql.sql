
/********************************************************************
 DAY 7 – JOINS, SUBQUERIES, SET OPERATORS, WINDOW FUNCTIONS AND CTEs
 SQL SERVER 2025
*/


 -- SET 2 – BANK LOAN PORTFOLIO



-- Question 1: Create BankLoanDB and its tables.

-- Task: Create Customers, Branches, Loans, Repayments
-- and Guarantors tables.

-- Answer:

CREATE DATABASE BankLoanDB;
GO

USE BankLoanDB;
GO

CREATE TABLE Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    City VARCHAR(50)
);

CREATE TABLE Branches
(
    BranchID INT IDENTITY(1,1) PRIMARY KEY,
    BranchName VARCHAR(100) NOT NULL,
    City VARCHAR(50)
);

CREATE TABLE Loans
(
    LoanID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    BranchID INT NOT NULL,
    LoanAmount DECIMAL(12,2) NOT NULL CHECK (LoanAmount > 0),
    LoanDate DATE NOT NULL,
    LoanStatus VARCHAR(20) NOT NULL,

    FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    FOREIGN KEY (BranchID) REFERENCES Branches(BranchID)
);

CREATE TABLE Repayments
(
    RepaymentID INT IDENTITY(1,1) PRIMARY KEY,
    LoanID INT NOT NULL,
    InstalmentNumber INT NOT NULL,
    DueDate DATE NOT NULL,
    PaymentDate DATE NULL,
    AmountPaid DECIMAL(10,2) NULL,
    PaymentStatus VARCHAR(20) NOT NULL,

    FOREIGN KEY (LoanID) REFERENCES Loans(LoanID),
    UNIQUE (LoanID,InstalmentNumber)
);

CREATE TABLE Guarantors
(
    GuarantorID INT IDENTITY(1,1) PRIMARY KEY,
    LoanID INT NOT NULL,
    BorrowerCustomerID INT NOT NULL,
    GuarantorCustomerID INT NOT NULL,

    FOREIGN KEY (LoanID) REFERENCES Loans(LoanID),
    FOREIGN KEY (BorrowerCustomerID) REFERENCES Customers(CustomerID),
    FOREIGN KEY (GuarantorCustomerID) REFERENCES Customers(CustomerID)
);
GO


-- Question 2: Insert sample data.

-- Answer:

INSERT INTO Customers (CustomerName,City)
VALUES
('Arun Kumar','Chennai'),
('Priya Sharma','Bangalore'),
('Rahul Verma','Mumbai'),
('Divya Raj','Chennai'),
('Karthik S','Coimbatore'),
('Meena R','Bangalore'),
('Vijay Kumar','Mumbai'),
('Anitha P','Chennai'),
('Suresh B','Madurai'),
('Nisha M','Salem');

INSERT INTO Branches (BranchName,City)
VALUES
('Chennai Main Branch','Chennai'),
('Bangalore Branch','Bangalore'),
('Mumbai Branch','Mumbai'),
('Coimbatore Branch','Coimbatore'),
('Delhi Branch','Delhi'),
('Salem Branch','Salem');

INSERT INTO Loans
(CustomerID,BranchID,LoanAmount,LoanDate,LoanStatus)
VALUES
(1,1,500000,'2026-01-10','ACTIVE'),
(1,2,200000,'2026-03-10','ACTIVE'),
(2,2,300000,'2026-02-15','ACTIVE'),
(3,3,400000,'2026-04-01','ACTIVE'),
(4,1,250000,'2026-05-10','ACTIVE'),
(5,4,150000,'2026-06-10','ACTIVE'),
(6,2,600000,'2026-07-10','ACTIVE'),
(7,3,350000,'2026-08-10','CLOSED'),
(8,1,450000,'2026-09-10','ACTIVE'),
(9,4,100000,'2026-10-10','ACTIVE');

INSERT INTO Repayments
(LoanID,InstalmentNumber,DueDate,PaymentDate,AmountPaid,PaymentStatus)
VALUES
(1,1,'2026-01-10','2026-01-10',10000,'PAID'),
(1,2,'2026-02-10','2026-02-11',10000,'PAID'),
(1,3,'2026-03-10',NULL,NULL,'UNPAID'),
(1,4,'2026-04-10',NULL,NULL,'UNPAID'),
(1,5,'2026-05-10',NULL,NULL,'UNPAID'),
(1,6,'2026-06-10',NULL,NULL,'UNPAID'),

(2,1,'2026-03-10','2026-03-10',8000,'PAID'),
(2,2,'2026-04-10','2026-04-10',8000,'PAID'),
(2,3,'2026-05-10','2026-05-10',8000,'PAID'),

(3,1,'2026-02-15','2026-02-15',9000,'PAID'),
(3,2,'2026-03-15','2026-03-16',9000,'PAID'),
(3,3,'2026-04-15',NULL,NULL,'UNPAID'),

(4,1,'2026-04-01','2026-04-01',12000,'PAID'),
(4,2,'2026-05-01','2026-05-01',12000,'PAID'),

(5,1,'2026-05-10','2026-05-10',7000,'PAID'),
(5,2,'2026-06-10',NULL,NULL,'UNPAID'),

(6,1,'2026-06-10','2026-06-10',5000,'PAID'),
(6,2,'2026-07-10','2026-07-10',5000,'PAID'),

(7,1,'2026-07-10','2026-07-10',15000,'PAID'),
(7,2,'2026-08-10','2026-08-10',15000,'PAID'),

(8,1,'2026-08-10','2026-08-10',11000,'PAID'),
(8,2,'2026-09-10','2026-09-10',11000,'PAID'),

(9,1,'2026-09-10',NULL,NULL,'UNPAID'),
(10,1,'2026-10-10','2026-10-10',4000,'PAID');

-- Insert guarantor relationships.
-- These records form a chain without creating a circular relationship.

INSERT INTO Guarantors
(LoanID,BorrowerCustomerID,GuarantorCustomerID)
VALUES
(1,1,2),
(2,1,3),
(3,2,4),
(4,3,5),
(5,4,6),
(6,5,7),
(7,6,8),
(8,7,9),
(9,8,10),
(10,9,1);
GO


-- Question 3: Write ten business queries.

-- Task 1: Find loans overdue by more than three instalments.

-- Answer:

SELECT
    l.LoanID,
    c.CustomerName,
    l.LoanAmount,
    COUNT(r.RepaymentID) AS OverdueInstalments
FROM Loans l
INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID
INNER JOIN Repayments r
    ON l.LoanID = r.LoanID
WHERE r.PaymentStatus = 'UNPAID'
AND r.DueDate < CAST(GETDATE() AS DATE)
GROUP BY l.LoanID,c.CustomerName,l.LoanAmount
HAVING COUNT(r.RepaymentID) > 3;


-- Task 2: Find customers with loans in more than one branch.

-- Answer:

SELECT
    c.CustomerName,
    COUNT(DISTINCT l.BranchID) AS BranchCount
FROM Customers c
INNER JOIN Loans l
    ON c.CustomerID = l.CustomerID
GROUP BY c.CustomerName
HAVING COUNT(DISTINCT l.BranchID) > 1;


-- Task 3: Find guarantors who are also borrowers using SELF JOIN.

-- Answer:

SELECT DISTINCT
    borrower.CustomerName AS BorrowerName,
    guarantor.CustomerName AS GuarantorName
FROM Guarantors g
INNER JOIN Customers borrower
    ON g.BorrowerCustomerID = borrower.CustomerID
INNER JOIN Customers guarantor
    ON g.GuarantorCustomerID = guarantor.CustomerID
WHERE EXISTS
(
    SELECT 1
    FROM Loans l
    WHERE l.CustomerID = g.GuarantorCustomerID
);


-- Task 4: Find branches with no loans.

-- Answer:

SELECT
    b.BranchID,
    b.BranchName
FROM Branches b
LEFT JOIN Loans l
    ON b.BranchID = l.BranchID
WHERE l.LoanID IS NULL;


-- Task 5: Display loan details with customer and branch names.

-- Answer:

SELECT
    l.LoanID,
    c.CustomerName,
    b.BranchName,
    l.LoanAmount,
    l.LoanStatus
FROM Loans l
INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID
INNER JOIN Branches b
    ON l.BranchID = b.BranchID;


-- Task 6: Find total loans and loan amount per branch.

-- Answer:

SELECT
    b.BranchName,
    COUNT(l.LoanID) AS TotalLoans,
    ISNULL(SUM(l.LoanAmount),0) AS TotalLoanAmount
FROM Branches b
LEFT JOIN Loans l
    ON b.BranchID = l.BranchID
GROUP BY b.BranchName;


-- Task 7: Display repayment history for each customer.

-- Answer:

SELECT
    c.CustomerName,
    l.LoanID,
    r.InstalmentNumber,
    r.AmountPaid,
    r.PaymentStatus
FROM Customers c
INNER JOIN Loans l
    ON c.CustomerID = l.CustomerID
INNER JOIN Repayments r
    ON l.LoanID = r.LoanID
ORDER BY c.CustomerName,r.InstalmentNumber;


-- Task 8: Find loans without repayment records.

-- Answer:

SELECT
    l.LoanID,
    c.CustomerName,
    l.LoanAmount
FROM Loans l
INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID
LEFT JOIN Repayments r
    ON l.LoanID = r.LoanID
WHERE r.RepaymentID IS NULL;


-- Task 9: Find customers who have acted as guarantors.

-- Answer:

SELECT DISTINCT
    c.CustomerID,
    c.CustomerName
FROM Customers c
INNER JOIN Guarantors g
    ON c.CustomerID = g.GuarantorCustomerID;


-- Task 10: Display customers and loans using FULL OUTER JOIN.

-- Answer:

SELECT
    c.CustomerName,
    l.LoanID,
    l.LoanAmount
FROM Customers c
FULL OUTER JOIN Loans l
    ON c.CustomerID = l.CustomerID;


-- Question 4: Use correlated subqueries to find customers
-- whose loan exposure exceeds their branch average.

-- Answer:

SELECT
    c.CustomerName,
    b.BranchName,
    l.LoanAmount
FROM Loans l
INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID
INNER JOIN Branches b
    ON l.BranchID = b.BranchID
WHERE l.LoanAmount >
(
    SELECT AVG(l2.LoanAmount)
    FROM Loans l2
    WHERE l2.BranchID = l.BranchID
);


-- Question 5: Find customers without recent repayments using NOT EXISTS.

-- Answer:

SELECT
    c.CustomerID,
    c.CustomerName
FROM Customers c
WHERE NOT EXISTS
(
    SELECT 1
    FROM Loans l
    INNER JOIN Repayments r
        ON l.LoanID = r.LoanID
    WHERE l.CustomerID = c.CustomerID
    AND r.PaymentDate >= DATEADD(DAY,-90,GETDATE())
);


-- Question 6: Find customers with recent repayments using EXISTS.

-- Answer:

SELECT
    c.CustomerID,
    c.CustomerName
FROM Customers c
WHERE EXISTS
(
    SELECT 1
    FROM Loans l
    INNER JOIN Repayments r
        ON l.LoanID = r.LoanID
    WHERE l.CustomerID = c.CustomerID
    AND r.PaymentDate >= DATEADD(DAY,-90,GETDATE())
);


-- Question 7: Calculate running repayment total using SUM() OVER.

-- Answer:

SELECT
    LoanID,
    InstalmentNumber,
    AmountPaid,

    SUM(ISNULL(AmountPaid,0)) OVER
    (
        PARTITION BY LoanID
        ORDER BY InstalmentNumber
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS RunningRepaymentTotal

FROM Repayments
ORDER BY LoanID,InstalmentNumber;


-- Question 8: Use LAG and LEAD to show the gap between instalments.

-- Answer:

SELECT
    LoanID,
    InstalmentNumber,
    DueDate,

    LAG(DueDate) OVER
    (
        PARTITION BY LoanID
        ORDER BY InstalmentNumber
    ) AS PreviousDueDate,

    LEAD(DueDate) OVER
    (
        PARTITION BY LoanID
        ORDER BY InstalmentNumber
    ) AS NextDueDate,

    DATEDIFF
    (
        DAY,
        LAG(DueDate) OVER
        (
            PARTITION BY LoanID
            ORDER BY InstalmentNumber
        ),
        DueDate
    ) AS DaysFromPreviousInstalment

FROM Repayments
ORDER BY LoanID,InstalmentNumber;


-- Question 9: Use FIRST_VALUE to display each customer's first loan date.

-- Answer:

SELECT
    c.CustomerName,
    l.LoanID,
    l.LoanDate,

    FIRST_VALUE(l.LoanDate) OVER
    (
        PARTITION BY l.CustomerID
        ORDER BY l.LoanDate
    ) AS FirstLoanDate

FROM Loans l
INNER JOIN Customers c
    ON l.CustomerID = c.CustomerID
ORDER BY c.CustomerName,l.LoanDate;


-- Question 10: Calculate moving average of the last three repayments.

-- Answer:

SELECT
    LoanID,
    InstalmentNumber,
    AmountPaid,

    AVG(AmountPaid) OVER
    (
        PARTITION BY LoanID
        ORDER BY InstalmentNumber
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS MovingAverageLastThree

FROM Repayments
WHERE AmountPaid IS NOT NULL
ORDER BY LoanID,InstalmentNumber;


-- Question 11: Write a recursive CTE for the guarantor chain.

-- Answer:

WITH GuarantorChain AS
(
    -- Anchor: Start with the first borrower.

    SELECT
        g.BorrowerCustomerID,
        g.GuarantorCustomerID,
        1 AS ChainLevel,
        CAST
        (
            CAST(g.BorrowerCustomerID AS VARCHAR(10))
            + ' -> ' +
            CAST(g.GuarantorCustomerID AS VARCHAR(10))
            AS VARCHAR(MAX)
        ) AS ChainPath
    FROM Guarantors g
    WHERE g.BorrowerCustomerID = 1

    UNION ALL

    -- Recursive part: Find who guarantees the previous guarantor.

    SELECT
        gc.BorrowerCustomerID,
        nextG.GuarantorCustomerID,
        gc.ChainLevel + 1,
        CAST
        (
            gc.ChainPath + ' -> ' +
            CAST(nextG.GuarantorCustomerID AS VARCHAR(10))
            AS VARCHAR(MAX)
        )
    FROM GuarantorChain gc
    INNER JOIN Guarantors nextG
        ON gc.GuarantorCustomerID = nextG.BorrowerCustomerID
    WHERE gc.ChainLevel < 5
    AND CHARINDEX
    (
        ' -> ' + CAST(nextG.GuarantorCustomerID AS VARCHAR(10)),
        gc.ChainPath
    ) = 0
)
SELECT
    BorrowerCustomerID,
    GuarantorCustomerID,
    ChainLevel,
    ChainPath
FROM GuarantorChain
ORDER BY ChainLevel
OPTION (MAXRECURSION 100);


-- Question 12: Explain window functions and CTEs.

-- Answer:

/*
SUM() OVER:
Calculates a running total without grouping rows into one record.

LAG:
Retrieves a value from the previous row.

LEAD:
Retrieves a value from the next row.

FIRST_VALUE:
Returns the first value in a window.

Moving Average:
Calculates the average over a defined group of previous rows
and the current row.

CTE:
A Common Table Expression is a temporary named result set
used by the query immediately following it.

Recursive CTE:
A CTE that refers to itself to process hierarchical or
repeating relationships.

MAXRECURSION:
Controls the maximum recursive iterations allowed.
*/


