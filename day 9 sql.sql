
/*
 DAY 9 – VIEWS, STORED PROCEDURES, FUNCTIONS AND CURSORS
 SQL SERVER 2025
*/



--  SET 2 – INSURANCE PREMIUM PROCESSING



-- Question 1: Create InsurancePremiumDB and tables.

-- Task:
-- Create Customers, Agents, Policies, Claims and RenewalAudit.

-- Answer:

CREATE DATABASE InsurancePremiumDB;
GO

USE InsurancePremiumDB;
GO

CREATE TABLE Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL
);
GO

CREATE TABLE Agents
(
    AgentID INT IDENTITY(1,1) PRIMARY KEY,
    AgentName VARCHAR(100) NOT NULL
);
GO

CREATE TABLE Policies
(
    PolicyID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyNumber VARCHAR(30) NOT NULL UNIQUE,
    CustomerID INT NOT NULL,
    AgentID INT NOT NULL,
    PolicyType VARCHAR(50) NOT NULL,
    PremiumAmount DECIMAL(12,2) NOT NULL CHECK (PremiumAmount > 0),
    PolicyStartDate DATE NOT NULL,
    PolicyEndDate DATE NOT NULL,
    PremiumDueDate DATE NOT NULL,
    PolicyStatus VARCHAR(20) NOT NULL,

    FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
    FOREIGN KEY (AgentID) REFERENCES Agents(AgentID)
);
GO

CREATE TABLE Claims
(
    ClaimID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyID INT NOT NULL,
    ClaimDate DATE NOT NULL,
    ClaimAmount DECIMAL(12,2) NOT NULL,
    ClaimStatus VARCHAR(20) NOT NULL,

    FOREIGN KEY (PolicyID) REFERENCES Policies(PolicyID)
);
GO

CREATE TABLE RenewalAudit
(
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyID INT NOT NULL,
    OldPremium DECIMAL(12,2),
    NewPremium DECIMAL(12,2),
    RenewalDate DATE NOT NULL,
    AuditDescription VARCHAR(200),

    FOREIGN KEY (PolicyID) REFERENCES Policies(PolicyID)
);
GO


-- Question 2: Insert sample data.

-- Answer:

INSERT INTO Customers(CustomerName)
VALUES
('Arun Kumar'),
('Priya Sharma'),
('Rahul Verma'),
('Divya Raj'),
('Karthik S');

INSERT INTO Agents(AgentName)
VALUES
('Ramesh Agent'),
('Suresh Agent'),
('Meena Agent');

INSERT INTO Policies
(PolicyNumber,CustomerID,AgentID,PolicyType,PremiumAmount,
 PolicyStartDate,PolicyEndDate,PremiumDueDate,PolicyStatus)
VALUES
('POL1001',1,1,'HEALTH',12000,
 DATEADD(DAY,-335,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,30,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,30,CAST(GETDATE() AS DATE)),'ACTIVE'),

('POL1002',2,1,'LIFE',18000,
 DATEADD(DAY,-300,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,60,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,60,CAST(GETDATE() AS DATE)),'ACTIVE'),

('POL1003',3,2,'HEALTH',15000,
 DATEADD(DAY,-330,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,10,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,10,CAST(GETDATE() AS DATE)),'ACTIVE'),

('POL1004',4,2,'VEHICLE',9000,
 DATEADD(DAY,-400,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),'ACTIVE'),

('POL1005',5,3,'LIFE',20000,
 DATEADD(DAY,-350,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,20,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,20,CAST(GETDATE() AS DATE)),'ACTIVE'),

('POL1006',1,3,'HEALTH',14000,
 DATEADD(DAY,-365,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,90,CAST(GETDATE() AS DATE)),
 DATEADD(DAY,90,CAST(GETDATE() AS DATE)),'ACTIVE');
GO

INSERT INTO Claims
(PolicyID,ClaimDate,ClaimAmount,ClaimStatus)
VALUES
(1,DATEADD(DAY,-20,CAST(GETDATE() AS DATE)),5000,'APPROVED'),
(2,DATEADD(DAY,-10,CAST(GETDATE() AS DATE)),3000,'PENDING'),
(3,DATEADD(DAY,-5,CAST(GETDATE() AS DATE)),7000,'REJECTED'),
(4,DATEADD(DAY,-2,CAST(GETDATE() AS DATE)),2000,'PENDING');
GO


-- Question 3: Create vw_PolicyDue.

-- Task:
-- List policies due within the next 30 days.
-- Do not expose sensitive customer information.

-- Answer:

CREATE VIEW dbo.vw_PolicyDue
AS
SELECT
    p.PolicyID,
    p.PolicyNumber,
    p.PolicyType,
    p.PremiumAmount,
    p.PolicyEndDate,
    p.PremiumDueDate,
    p.PolicyStatus,
    a.AgentName
FROM dbo.Policies p
INNER JOIN dbo.Agents a
    ON p.AgentID = a.AgentID
WHERE p.PolicyEndDate >= CAST(GETDATE() AS DATE)
AND p.PolicyEndDate < DATEADD(DAY,31,CAST(GETDATE() AS DATE))
AND p.PolicyStatus = 'ACTIVE';
GO

-- Display policies due within 30 days.

SELECT *
FROM dbo.vw_PolicyDue;
GO


-- Question 4: Create usp_RenewPolicy.

-- Task:
-- Validate the policy is active.
-- Check that there is no pending claim.
-- Recalculate premium.
-- Update policy dates and premium.
-- Insert an audit record.
-- Perform everything in one transaction.

-- Answer:

CREATE PROCEDURE dbo.usp_RenewPolicy
    @PolicyID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OldPremium DECIMAL(12,2);
    DECLARE @NewPremium DECIMAL(12,2);

    BEGIN TRY

        BEGIN TRANSACTION;

        SELECT
            @OldPremium = PremiumAmount
        FROM dbo.Policies WITH (UPDLOCK,HOLDLOCK)
        WHERE PolicyID = @PolicyID
        AND PolicyStatus = 'ACTIVE';

        IF @OldPremium IS NULL
            THROW 51001, 'Policy does not exist or is not active.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM dbo.Claims
            WHERE PolicyID = @PolicyID
            AND ClaimStatus = 'PENDING'
        )
            THROW 51002, 'Policy has a pending claim and cannot be renewed.', 1;

        -- Example renewal calculation: increase premium by 5 percent.

        SET @NewPremium = @OldPremium * 1.05;

        UPDATE dbo.Policies
        SET
            PremiumAmount = @NewPremium,
            PolicyStartDate = PolicyEndDate,
            PolicyEndDate = DATEADD(YEAR,1,PolicyEndDate),
            PremiumDueDate = DATEADD(YEAR,1,PremiumDueDate)
        WHERE PolicyID = @PolicyID;

        INSERT INTO dbo.RenewalAudit
        (PolicyID,OldPremium,NewPremium,RenewalDate,AuditDescription)
        VALUES
        (
            @PolicyID,
            @OldPremium,
            @NewPremium,
            CAST(GETDATE() AS DATE),
            'Policy renewed successfully'
        );

        COMMIT TRANSACTION;

        PRINT 'Policy renewed successfully.';

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO


-- Question 5: Execute usp_RenewPolicy.

-- Task:
-- Renew a policy without a pending claim.

-- Answer:

EXEC dbo.usp_RenewPolicy
    @PolicyID = 5;
GO

-- Display renewal audit.

SELECT *
FROM dbo.RenewalAudit;
GO


-- Question 6: Create scalar function
-- fn_PremiumWithNoClaimDiscount.

-- Task:
-- Return premium after a 10 percent discount
-- when the policy has no claims.

-- Answer:

CREATE FUNCTION dbo.fn_PremiumWithNoClaimDiscount
(
    @PolicyID INT
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @Premium DECIMAL(12,2);
    DECLARE @ClaimCount INT;

    SELECT @Premium = PremiumAmount
    FROM dbo.Policies
    WHERE PolicyID = @PolicyID;

    SELECT @ClaimCount = COUNT(*)
    FROM dbo.Claims
    WHERE PolicyID = @PolicyID;

    IF @Premium IS NULL
        RETURN NULL;

    IF @ClaimCount = 0
        SET @Premium = @Premium * 0.90;

    RETURN @Premium;
END;
GO

-- Execute scalar function.

SELECT
    PolicyID,
    PolicyNumber,
    PremiumAmount,
    dbo.fn_PremiumWithNoClaimDiscount(PolicyID)
        AS PremiumAfterDiscount
FROM dbo.Policies;
GO


-- Question 7: Create inline table-valued function
-- returning renewal quotes for an agent.

-- Task:
-- Return policies belonging to an agent with calculated renewal quotes.

-- Answer:

CREATE FUNCTION dbo.fn_AgentRenewalQuotes
(
    @AgentID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        p.PolicyID,
        p.PolicyNumber,
        p.AgentID,
        p.PremiumAmount AS CurrentPremium,

        CASE
            WHEN NOT EXISTS
            (
                SELECT 1
                FROM dbo.Claims c
                WHERE c.PolicyID = p.PolicyID
            )
            THEN p.PremiumAmount * 0.90
            ELSE p.PremiumAmount * 1.05
        END AS RenewalQuote

    FROM dbo.Policies p
    WHERE p.AgentID = @AgentID
);
GO

-- Execute table-valued function.

SELECT *
FROM dbo.fn_AgentRenewalQuotes(1);
GO

-- Explanation:

/*
Scalar function:
Returns one value.
Calling a scalar function repeatedly for many rows can add
CPU overhead, especially when the optimizer cannot inline it.

Inline table-valued function:
Returns a relational result set.
It is generally easier for the optimizer to combine
with the outer query.

Stored procedure:
Used to perform renewal operations, update data and
write audit records.
*/


-- Question 8: Create a cursor over policies with lapsed premiums.

-- Task:
-- Find active policies whose premium due date has passed.
-- Update their status and log each change.

-- Answer:

CREATE TABLE dbo.PolicyStatusLog
(
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyID INT NOT NULL,
    OldStatus VARCHAR(20),
    NewStatus VARCHAR(20),
    ChangeDate DATETIME2 NOT NULL
);
GO

DECLARE @LapsedPolicyID INT;

DECLARE PolicyCursor CURSOR FAST_FORWARD
FOR
SELECT PolicyID
FROM dbo.Policies
WHERE PremiumDueDate < CAST(GETDATE() AS DATE)
AND PolicyStatus = 'ACTIVE';

OPEN PolicyCursor;

FETCH NEXT FROM PolicyCursor INTO @LapsedPolicyID;

WHILE @@FETCH_STATUS = 0
BEGIN

    UPDATE dbo.Policies
    SET PolicyStatus = 'LAPSED'
    WHERE PolicyID = @LapsedPolicyID
    AND PolicyStatus = 'ACTIVE';

    IF @@ROWCOUNT > 0
    BEGIN
        INSERT INTO dbo.PolicyStatusLog
        (PolicyID,OldStatus,NewStatus,ChangeDate)
        VALUES
        (
            @LapsedPolicyID,
            'ACTIVE',
            'LAPSED',
            SYSDATETIME()
        );
    END;

    FETCH NEXT FROM PolicyCursor INTO @LapsedPolicyID;

END;

CLOSE PolicyCursor;
DEALLOCATE PolicyCursor;
GO


-- Question 9: Rewrite cursor using set-based UPDATE.

-- Task:
-- Update all lapsed policies and log the changes
-- without processing rows one by one.

-- Answer:

UPDATE dbo.Policies
SET PolicyStatus = 'LAPSED'
OUTPUT
    inserted.PolicyID,
    deleted.PolicyStatus,
    inserted.PolicyStatus,
    SYSDATETIME()
INTO dbo.PolicyStatusLog
(
    PolicyID,
   OldStatus,
   NewStatus,
   ChangeDate
)
WHERE PremiumDueDate < CAST(GETDATE() AS DATE)
AND PolicyStatus = 'ACTIVE';
GO





