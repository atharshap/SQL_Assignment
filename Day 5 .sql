


-- Set 2 – Bank Branch Accounts
/*
Answer:

I separated the bank data into different tables to avoid duplicate customer, branch and manager information.

Tables:
- Customers – customer details and address.
- Branches – branch details.
- RelationshipManagers – manager details.
- AccountTypes – account type details.
- Accounts – account number, balance and customer/branch/manager references.
Keys:
- AccountNumber is a candidate key because it uniquely identifies an account.
- AccountID is the primary key.
- CustomerID, BranchID and ManagerID are foreign keys.
- A composite key can be CustomerID + AccountID in a separate AccountCustomers table if joint accounts are supported.
*/

-- Question 2: Create tables with data types, constraints, cascading rules and JSON KYC.
CREATE DATABASE BankDB;
GO

USE BankDB;
GO

CREATE TABLE Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    Address VARCHAR(200) NOT NULL
);

CREATE TABLE Branches
(
    BranchID INT IDENTITY(1,1) PRIMARY KEY,
    BranchName VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE RelationshipManagers
(
    ManagerID INT IDENTITY(1,1) PRIMARY KEY,
    ManagerName VARCHAR(100) NOT NULL
);

CREATE TABLE AccountTypes
(
    AccountTypeID INT IDENTITY(1,1) PRIMARY KEY,
    AccountTypeName VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Accounts
(
    AccountID INT IDENTITY(1,1) PRIMARY KEY,
    AccountNumber VARCHAR(20) UNIQUE NOT NULL,
    CustomerID INT NOT NULL,
    BranchID INT NOT NULL,
    ManagerID INT NOT NULL,
    AccountTypeID INT NOT NULL,
    Balance DECIMAL(12,2) DEFAULT 0 CHECK (Balance >= 0),
    OpenedDate DATE DEFAULT GETDATE(),
    KYCDetails NVARCHAR(MAX) NOT NULL,

    CHECK (ISJSON(KYCDetails) = 1),

    FOREIGN KEY (CustomerID)
        REFERENCES Customers(CustomerID),

    FOREIGN KEY (BranchID)
        REFERENCES Branches(BranchID),

    FOREIGN KEY (ManagerID)
        REFERENCES RelationshipManagers(ManagerID),

    FOREIGN KEY (AccountTypeID)
        REFERENCES AccountTypes(AccountTypeID)
);

-- Question 3: Differentiate DROP, TRUNCATE and DELETE by running them on a test table.
CREATE TABLE DeleteTest
(
    ID INT IDENTITY(1,1) PRIMARY KEY,
    Name VARCHAR(50)
);

INSERT INTO DeleteTest (Name)
VALUES ('A'), ('B'), ('C');

SELECT * FROM DeleteTest;

DELETE FROM DeleteTest
WHERE ID = 2;

SELECT * FROM DeleteTest;

TRUNCATE TABLE DeleteTest;

SELECT * FROM DeleteTest;

DROP TABLE DeleteTest;

-- Question 4: Insert, update and delete using OUTPUT to capture deleted rows into an archive table.

CREATE TABLE AccountArchive
(
    AccountID INT,
    AccountNumber VARCHAR(20),
    CustomerID INT,
    Balance DECIMAL(12,2),
    DeletedDate DATETIME DEFAULT GETDATE()
);

-- DELETE with OUTPUT

DELETE FROM Accounts
OUTPUT
    deleted.AccountID,
    deleted.AccountNumber,
    deleted.CustomerID,
    deleted.Balance
INTO AccountArchive
    (AccountID, AccountNumber, CustomerID, Balance)
WHERE AccountID = 5;

-- UPDATE with OUTPUT

UPDATE Accounts
SET Balance = Balance + 1000
OUTPUT
    deleted.AccountID,
    deleted.Balance AS OldBalance,
    inserted.Balance AS NewBalance
WHERE AccountID = 1;

-- INSERT with OUTPUT

INSERT INTO Accounts
(
    AccountNumber,
    CustomerID,
    BranchID,
    ManagerID,
    AccountTypeID,
    Balance,
    KYCDetails
)
OUTPUT inserted.AccountID, inserted.AccountNumber
VALUES
(
    'ACC1001',
    1,
    1,
    1,
    1,
    5000,
    '{"PAN":"ABCDE1234F","Verified":true}'
);

-- Question 5: Use WHERE with AND, OR, IN, BETWEEN and LIKE to retrieve accounts opened last quarter with balance above a threshold.

SELECT
    A.AccountNumber AS AccNo,
    C.CustomerName AS Customer,
    B.BranchName AS Branch,
    A.Balance AS AccountBalance,
    A.OpenedDate AS OpeningDate
FROM Accounts A
JOIN Customers C
    ON A.CustomerID = C.CustomerID
JOIN Branches B
    ON A.BranchID = B.BranchID
WHERE
    A.OpenedDate >= DATEADD(QUARTER, -1,
        DATEADD(QUARTER, DATEDIFF(QUARTER, 0, GETDATE()), 0))
    AND A.OpenedDate < DATEADD(QUARTER,
        DATEDIFF(QUARTER, 0, GETDATE()), 0)
    AND A.Balance > 10000
    AND A.AccountTypeID IN (1, 2)
    AND A.AccountNumber LIKE 'ACC%'
    AND A.Balance BETWEEN 10000 AND 1000000
    AND (B.BranchName = 'Main Branch'
         OR B.BranchName = 'City Branch');




--SET 2 – INSURANCE POLICY REPORTING
--Question 1 – Create database and tables
CREATE DATABASE InsuranceDB;
GO

USE InsuranceDB;
GO

ALTER DATABASE InsuranceDB
SET COMPATIBILITY_LEVEL = 170;
GO

-- Customers
CREATE TABLE Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    DOB DATE NOT NULL,
    City VARCHAR(50)
);
GO

-- Insurance Products
CREATE TABLE Products
(
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    ProductName VARCHAR(100) NOT NULL,
    ProductType VARCHAR(50) NOT NULL
);
GO

-- Agents
CREATE TABLE Agents
(
    AgentID INT IDENTITY(1,1) PRIMARY KEY,
    AgentName VARCHAR(100) NOT NULL,
    City VARCHAR(50)
);
GO

-- Policies
CREATE TABLE Policies
(
    PolicyID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyNumber VARCHAR(30) NOT NULL UNIQUE,
    CustomerID INT NOT NULL,
    ProductID INT NOT NULL,
    AgentID INT NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    AnnualPremium DECIMAL(12,2) NOT NULL
        CHECK (AnnualPremium >= 0),
    PolicyStatus VARCHAR(20) NOT NULL,
    Riders JSON NOT NULL,

    FOREIGN KEY (CustomerID)
        REFERENCES Customers(CustomerID),

    FOREIGN KEY (ProductID)
        REFERENCES Products(ProductID),

    FOREIGN KEY (AgentID)
        REFERENCES Agents(AgentID),

    CHECK (EndDate > StartDate)
);
GO

-- Claims
CREATE TABLE Claims
(
    ClaimID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyID INT NOT NULL,
    ClaimDate DATE NOT NULL,
    ClaimAmount DECIMAL(12,2) NOT NULL
        CHECK (ClaimAmount >= 0),
    ClaimStatus VARCHAR(20) NOT NULL,

    FOREIGN KEY (PolicyID)
        REFERENCES Policies(PolicyID)
);
GO


--Question 2 – Insert sample data
-- Customers
INSERT INTO Customers
(CustomerName, DOB, City)
VALUES
('Arun Kumar', '1990-05-15', 'Chennai'),
('Priya Sharma', '1985-08-22', 'Bangalore'),
('Rahul Verma', '2000-01-10', 'Mumbai'),
('Divya Raj', '1975-03-20', 'Chennai'),
('Karthik S', '1995-11-12', 'Coimbatore'),
('Meena R', '1965-06-01', 'Bangalore'),
('Vijay Kumar', '1988-02-05', 'Mumbai'),
('Anitha P', '2002-07-18', 'Chennai'),
('Suresh B', '1958-12-25', 'Madurai'),
('Nisha M', '1998-09-30', 'Salem');
GO

-- Products
INSERT INTO Products
(ProductName, ProductType)
VALUES
('Health Insurance', 'Health'),
('Life Insurance', 'Life'),
('Motor Insurance', 'Motor'),
('Travel Insurance', 'Travel'),
('Critical Care Plan', 'Health');
GO

-- Agents
INSERT INTO Agents
(AgentName, City)
VALUES
('Agent Arun', 'Chennai'),
('Agent Priya', 'Bangalore'),
('Agent Rahul', 'Mumbai'),
('Agent Divya', 'Chennai'),
('Agent Karthik', 'Coimbatore');
GO

-- Policies
INSERT INTO Policies
(PolicyNumber, CustomerID, ProductID, AgentID,
 StartDate, EndDate, AnnualPremium, PolicyStatus, Riders)
VALUES
('POL1001',1,1,1,'2026-01-01',DATEADD(DAY,10,GETDATE()),12000,'ACTIVE',
 '{"riders":[{"name":"critical illness"},{"name":"accidental death"}]}'),

('POL1002',1,2,1,'2026-02-01',DATEADD(DAY,45,GETDATE()),15000,'ACTIVE',
 '{"riders":[{"name":"accidental death"}]}'),

('POL1003',2,1,2,'2026-03-01',DATEADD(DAY,20,GETDATE()),18000,'ACTIVE',
 '{"riders":[{"name":"critical illness"}]}'),

('POL1004',2,3,2,'2026-04-01','2027-04-01',10000,'ACTIVE',
 '{"riders":[{"name":"road assistance"}]}'),

('POL1005',3,4,3,'2026-05-01','2027-05-01',5000,'ACTIVE',
 '{"riders":[{"name":"baggage protection"}]}'),

('POL1006',4,1,4,'2026-06-01','2027-06-01',20000,'ACTIVE',
 '{"riders":[{"name":"critical illness"}]}'),

('POL1007',5,2,5,'2026-07-01','2027-07-01',25000,'ACTIVE',
 '{"riders":[{"name":"accidental death"}]}'),

('POL1008',6,5,1,'2026-08-01','2027-08-01',22000,'ACTIVE',
 '{"riders":[{"name":"critical illness"}]}'),

('POL1009',7,3,3,'2026-09-01','2027-09-01',8000,'ACTIVE',
 '{"riders":[{"name":"road assistance"}]}'),

('POL1010',8,4,4,'2026-10-01','2026-11-30',6000,'ACTIVE',
 '{"riders":[{"name":"travel protection"}]}');
GO

-- Claims
INSERT INTO Claims
(PolicyID, ClaimDate, ClaimAmount, ClaimStatus)
VALUES
(1,'2026-03-01',5000,'APPROVED'),
(1,'2026-05-01',2000,'APPROVED'),
(3,'2026-06-01',10000,'APPROVED'),
(4,'2026-07-01',3000,'PENDING'),
(6,'2026-08-01',15000,'APPROVED'),
(7,'2026-09-01',4000,'APPROVED'),
(9,'2026-10-01',2500,'APPROVED');
GO


--Question 3 – Eight reporting queries
--Query 1: Policies expiring in the next 30 days
SELECT
    PolicyNumber,
    EndDate,
    DATEDIFF(DAY, GETDATE(), EndDate) AS DaysRemaining
FROM Policies
WHERE EndDate BETWEEN CAST(GETDATE() AS DATE)
                  AND DATEADD(DAY, 30, CAST(GETDATE() AS DATE))
  AND PolicyStatus = 'ACTIVE'
ORDER BY EndDate;


--Expected result: Active policies whose expiry dates fall within the next 30 days.

--Query 2: Premium per product
SELECT
    pr.ProductName,
    COUNT(p.PolicyID) AS TotalPolicies,
    SUM(p.AnnualPremium) AS TotalPremium,
    ROUND(AVG(p.AnnualPremium), 2) AS AveragePremium
FROM Products pr
LEFT JOIN Policies p
    ON pr.ProductID = p.ProductID
GROUP BY pr.ProductName
ORDER BY TotalPremium DESC;


--Expected result: Total and average premium for each insurance product.

--Query 3: Customers with more than one active policy
SELECT
    c.CustomerName,
    COUNT(p.PolicyID) AS ActivePolicyCount
FROM Customers c
INNER JOIN Policies p
    ON c.CustomerID = p.CustomerID
WHERE p.PolicyStatus = 'ACTIVE'
GROUP BY c.CustomerName
HAVING COUNT(p.PolicyID) > 1;


--Expected result: Customers holding more than one active insurance policy.

--Query 4: Claim ratio per product
SELECT
    pr.ProductName,
    SUM(p.AnnualPremium) AS TotalPremium,
    ISNULL(SUM(cl.ClaimAmount), 0) AS TotalClaims,
    ROUND
    (
        ISNULL(SUM(cl.ClaimAmount), 0) * 100.0 /
        NULLIF(SUM(p.AnnualPremium), 0),
        2
    ) AS ClaimRatioPercentage
FROM Products pr
LEFT JOIN Policies p
    ON pr.ProductID = p.ProductID
LEFT JOIN Claims cl
    ON p.PolicyID = cl.PolicyID
GROUP BY pr.ProductName
ORDER BY ClaimRatioPercentage DESC;


--Expected result: Claims amount compared with premium amount for each product.

--Note: This query uses the simple claims-to-premium ratio for the assignment demonstration. In a production actuarial report, premiums should be aggregated separately before joining to claims to avoid multiplying premium amounts when a policy has multiple claims.

--Query 5: Policies without claims
SELECT
    p.PolicyNumber,
    c.CustomerName,
    pr.ProductName
FROM Policies p
INNER JOIN Customers c
    ON p.CustomerID = c.CustomerID
INNER JOIN Products pr
    ON p.ProductID = pr.ProductID
LEFT JOIN Claims cl
    ON p.PolicyID = cl.PolicyID
WHERE cl.ClaimID IS NULL;


--Expected result: Policies that have no claim records.

--Query 6: Average premium by age band
SELECT
    CASE
        WHEN DATEDIFF(YEAR, c.DOB, GETDATE()) < 30
            THEN 'Below 30'
        WHEN DATEDIFF(YEAR, c.DOB, GETDATE()) BETWEEN 30 AND 49
            THEN '30-49'
        WHEN DATEDIFF(YEAR, c.DOB, GETDATE()) BETWEEN 50 AND 59
            THEN '50-59'
        ELSE '60 and above'
    END AS AgeBand,

    ROUND(AVG(p.AnnualPremium), 2) AS AveragePremium

FROM Customers c
INNER JOIN Policies p
    ON c.CustomerID = p.CustomerID
GROUP BY
    CASE
        WHEN DATEDIFF(YEAR, c.DOB, GETDATE()) < 30
            THEN 'Below 30'
        WHEN DATEDIFF(YEAR, c.DOB, GETDATE()) BETWEEN 30 AND 49
            THEN '30-49'
        WHEN DATEDIFF(YEAR, c.DOB, GETDATE()) BETWEEN 50 AND 59
            THEN '50-59'
        ELSE '60 and above'
    END
ORDER BY AgeBand;


--Expected result: Average annual premium for each age group.

--Query 7: Monthly new policies
SELECT
    FORMAT(StartDate, 'yyyy-MM') AS PolicyMonth,
    COUNT(*) AS NewPolicies,
    SUM(AnnualPremium) AS TotalPremium
FROM Policies
GROUP BY FORMAT(StartDate, 'yyyy-MM')
ORDER BY PolicyMonth;


--Expected result: Number of policies started in each month and total premium for that month.

--Query 8: Top 5 agents by premium
SELECT TOP 5
    a.AgentName,
    COUNT(p.PolicyID) AS PoliciesSold,
    SUM(p.AnnualPremium) AS TotalPremium
FROM Agents a
INNER JOIN Policies p
    ON a.AgentID = p.AgentID
GROUP BY a.AgentName
ORDER BY TotalPremium DESC;


--Expected result: Five agents ranked by total premium generated.
--Question 4 – DATEADD, DATEDIFF, CASE and string functions
--A. Using DATEADD and DATEDIFF
SELECT
    PolicyNumber,
    StartDate,
    EndDate,
    DATEADD(DAY, 30, StartDate) AS DateAfter30Days,
    DATEDIFF(DAY, GETDATE(), EndDate) AS DaysUntilExpiry
FROM Policies;


--B. Age bands using CASE
SELECT
    CustomerName,
    DOB,
    DATEDIFF(YEAR, DOB, GETDATE()) AS ApproxAge,

    CASE
        WHEN DATEDIFF(YEAR, DOB, GETDATE()) < 30
            THEN 'Young'
        WHEN DATEDIFF(YEAR, DOB, GETDATE()) BETWEEN 30 AND 49
            THEN 'Middle Age'
        ELSE 'Senior'
    END AS AgeCategory

FROM Customers;


--C. Mask policy numbers
SELECT
    PolicyNumber,
    CONCAT
    (
        LEFT(PolicyNumber, 3),
        '*****',
        RIGHT(PolicyNumber, 2)
    ) AS MaskedPolicyNumber
FROM Policies;


--Expected result: Policy numbers displayed with the middle characters hidden, for example POL*****01.

--Question 5 – Native JSON, JSON_VALUE and OPENJSON
--A. JSON_VALUE to retrieve rider information
SELECT
    PolicyNumber,
    JSON_VALUE(Riders, '$.riders[0].name') AS FirstRider
FROM Policies;


--Expected result: The first rider name stored in each policy's JSON data.
--B. OPENJSON to find Critical Illness riders
SELECT
    p.PolicyNumber,
    c.CustomerName,
    j.RiderName
FROM Policies p
INNER JOIN Customers c
    ON p.CustomerID = c.CustomerID

CROSS APPLY OPENJSON(p.Riders, '$.riders')
WITH
(
    RiderName VARCHAR(100) '$.name'
) j

WHERE j.RiderName = 'critical illness';


--Expected result: Policies that contain the Critical Illness rider.
--C. View all riders
SELECT
    p.PolicyNumber,
    j.RiderName
FROM Policies p

CROSS APPLY OPENJSON(p.Riders, '$.riders')
WITH
(
    RiderName VARCHAR(100) '$.name'
) j;


--Expected result: Every rider associated with every policy.

--Question 6 – GROUP BY, HAVING and WHERE
--Example query
SELECT
    ProductID,
    COUNT(*) AS PolicyCount,
    SUM(AnnualPremium) AS TotalPremium
FROM Policies
WHERE PolicyStatus = 'ACTIVE'
GROUP BY ProductID
HAVING COUNT(*) > 1;



--Question 7 – Demonstrate different JOIN types
--A. INNER JOIN
--Returns only matching rows from both tables.
SELECT
    c.CustomerName,
    p.PolicyNumber
FROM Customers c
INNER JOIN Policies p
    ON c.CustomerID = p.CustomerID;


--Use: Customers who have policies.

--B. LEFT JOIN
Returns all customers, including those without policies.
SELECT
    c.CustomerName,
    p.PolicyNumber
FROM Customers c
LEFT JOIN Policies p
    ON c.CustomerID = p.CustomerID;


--Use: To identify customers who do not hold policies.

--C. RIGHT JOIN
Returns all policies and matching customers.
SELECT
    c.CustomerName,
    p.PolicyNumber
FROM Customers c
RIGHT JOIN Policies p
    ON c.CustomerID = p.CustomerID;



--D. FULL OUTER JOIN
--Returns matched and unmatched records from both tables.
SELECT
    p.PolicyNumber,
    cl.ClaimID,
    cl.ClaimAmount
FROM Policies p
FULL OUTER JOIN Claims cl
    ON p.PolicyID = cl.PolicyID;


--Use: To compare policies and claims, including policies without claims.

--E. CROSS JOIN
--Returns all possible combinations of rows from two tables.
SELECT
    pr.ProductName,
    a.AgentName
FROM Products pr
CROSS JOIN Agents a;



