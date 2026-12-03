
/*
 DAY 8 – TRANSACTIONS, ERROR HANDLING, CONCURRENCY AND INDEXING
 SQL SERVER 2025
 */



-- SET 2 – AIRLINE SEAT BOOKING


-- Task 1: Create AirlineBookingDB and required tables.

-- Answer:

CREATE DATABASE AirlineBookingDB;
GO

USE AirlineBookingDB;
GO

ALTER DATABASE AirlineBookingDB
SET ALLOW_SNAPSHOT_ISOLATION ON;
GO

CREATE TABLE Flights
(
    FlightID INT PRIMARY KEY,
    FlightNumber VARCHAR(20) NOT NULL,
    FlightDate DATE NOT NULL
);
GO

CREATE TABLE Seats
(
    FlightID INT NOT NULL,
    SeatNumber VARCHAR(10) NOT NULL,
    SeatStatus VARCHAR(20) NOT NULL
        CHECK (SeatStatus IN ('AVAILABLE','BOOKED')),

    PRIMARY KEY (FlightID,SeatNumber),

    FOREIGN KEY (FlightID) REFERENCES Flights(FlightID)
);
GO

CREATE TABLE Bookings
(
    BookingID INT IDENTITY(1,1) PRIMARY KEY,
    FlightID INT NOT NULL,
    SeatNumber VARCHAR(10) NOT NULL,
    PassengerName VARCHAR(100) NOT NULL,
    BookingDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

    FOREIGN KEY (FlightID,SeatNumber)
        REFERENCES Seats(FlightID,SeatNumber),

    -- Prevent two bookings for the same flight seat.
    UNIQUE (FlightID,SeatNumber)
);
GO


-- Task 2: Insert flight and seat sample data.

-- Answer:

INSERT INTO Flights (FlightID,FlightNumber,FlightDate)
VALUES
(1,'AI101','2026-12-01'),
(2,'AI202','2026-12-02');

INSERT INTO Seats (FlightID,SeatNumber,SeatStatus)
VALUES
(1,'A1','AVAILABLE'),
(1,'A2','AVAILABLE'),
(1,'A3','AVAILABLE'),
(1,'A4','AVAILABLE'),
(1,'A5','AVAILABLE'),
(2,'A1','AVAILABLE'),
(2,'A2','AVAILABLE'),
(2,'A3','AVAILABLE');
GO


-- Task 3: Write a booking transaction using UPDLOCK.

-- Answer:

DECLARE
    @FlightID INT = 1,
    @SeatNumber VARCHAR(10) = 'A1',
    @PassengerName VARCHAR(100) = 'Arun Kumar',
    @SeatStatus VARCHAR(20);

BEGIN TRY

    BEGIN TRANSACTION;

    -- UPDLOCK prevents another transaction from simultaneously
    -- acquiring an update lock on this seat record.

    SELECT @SeatStatus = SeatStatus
    FROM Seats WITH (UPDLOCK,HOLDLOCK)
    WHERE FlightID = @FlightID
    AND SeatNumber = @SeatNumber;

    IF @SeatStatus IS NULL
        THROW 50101,'Seat does not exist.',1;

    IF @SeatStatus <> 'AVAILABLE'
        THROW 50102,'Seat is already booked.',1;

    -- Insert booking.
    INSERT INTO Bookings
    (
        FlightID,
        SeatNumber,
        PassengerName
    )
    VALUES
    (
        @FlightID,
        @SeatNumber,
        @PassengerName
    );

    -- Update seat status.
    UPDATE Seats
    SET SeatStatus = 'BOOKED'
    WHERE FlightID = @FlightID
    AND SeatNumber = @SeatNumber;

    COMMIT TRANSACTION;

    PRINT 'Seat booked successfully.';

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT ERROR_MESSAGE();
    THROW;

END CATCH;
GO


-- Task 4: Verify booking and seat status.

-- Answer:

SELECT *
FROM Seats
WHERE FlightID = 1;

SELECT *
FROM Bookings;
GO


-- Task 5: Demonstrate concurrent booking under READ COMMITTED.

-- Answer:

-- Reset A2 before testing, if it is not already booked.
UPDATE Seats
SET SeatStatus = 'AVAILABLE'
WHERE FlightID = 1
AND SeatNumber = 'A2';

DELETE FROM Bookings
WHERE FlightID = 1
AND SeatNumber = 'A2';
GO


--SESSION 1:

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

BEGIN TRANSACTION;

SELECT SeatStatus
FROM Seats
WHERE FlightID = 1
AND SeatNumber = 'A2';

WAITFOR DELAY '00:00:10';

INSERT INTO Bookings
(FlightID,SeatNumber,PassengerName)
VALUES
(1,'A2','Passenger One');

UPDATE Seats
SET SeatStatus = 'BOOKED'
WHERE FlightID = 1
AND SeatNumber = 'A2';

COMMIT TRANSACTION;


SESSION 2:
Start while Session 1 is waiting.

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

BEGIN TRANSACTION;

SELECT SeatStatus
FROM Seats
WHERE FlightID = 1
AND SeatNumber = 'A2';

WAITFOR DELAY '00:00:02';

INSERT INTO Bookings
(FlightID,SeatNumber,PassengerName)
VALUES
(1,'A2','Passenger Two');

UPDATE Seats
SET SeatStatus = 'BOOKED'
WHERE FlightID = 1
AND SeatNumber = 'A2';

COMMIT TRANSACTION;


/*EXPECTED RESULT:

Both sessions may initially read AVAILABLE because a normal
READ COMMITTED SELECT does not reserve the seat.

The UNIQUE constraint on (FlightID,SeatNumber) prevents
two committed bookings for the same seat.

One transaction succeeds and the other receives a duplicate
key error or waits before receiving the error.

The booking operation should use UPDLOCK and HOLDLOCK
to check and reserve the seat safely.
*/


-- Task 6: Demonstrate concurrent booking using SNAPSHOT.

-- Answer:


--SESSION 1:

SET TRANSACTION ISOLATION LEVEL SNAPSHOT;

BEGIN TRANSACTION;

SELECT SeatStatus
FROM Seats
WHERE FlightID = 1
AND SeatNumber = 'A3';

WAITFOR DELAY '00:00:10';

UPDATE Seats
SET SeatStatus = 'BOOKED'
WHERE FlightID = 1
AND SeatNumber = 'A3';

INSERT INTO Bookings
(FlightID,SeatNumber,PassengerName)
VALUES
(1,'A3','Snapshot Passenger One');

COMMIT TRANSACTION;


--SESSION 2:
--Start while Session 1 is waiting.

SET TRANSACTION ISOLATION LEVEL SNAPSHOT;

BEGIN TRANSACTION;

SELECT SeatStatus
FROM Seats
WHERE FlightID = 1
AND SeatNumber = 'A3';

WAITFOR DELAY '00:00:02';

UPDATE Seats
SET SeatStatus = 'BOOKED'
WHERE FlightID = 1
AND SeatNumber = 'A3';

INSERT INTO Bookings
(FlightID,SeatNumber,PassengerName)
VALUES
(1,'A3','Snapshot Passenger Two');

COMMIT TRANSACTION;


/*EXPECTED RESULT:

SNAPSHOT reads from a transactionally consistent version
of the data.

If both transactions try to update the same row, SQL Server
can abort one with a snapshot update conflict.

The UNIQUE constraint also prevents duplicate seat bookings.
*/


-- Task 7: Demonstrate concurrent booking using SERIALIZABLE.

-- Answer:


--SESSION 1:

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

BEGIN TRANSACTION;

SELECT SeatStatus
FROM Seats
WHERE FlightID = 1
AND SeatNumber = 'A4';

WAITFOR DELAY '00:00:10';

INSERT INTO Bookings
(FlightID,SeatNumber,PassengerName)
VALUES
(1,'A4','Serializable Passenger One');

UPDATE Seats
SET SeatStatus = 'BOOKED'
WHERE FlightID = 1
AND SeatNumber = 'A4';

COMMIT TRANSACTION;


/*SESSION 2:
Start while Session 1 is waiting.*/

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

BEGIN TRANSACTION;

SELECT SeatStatus
FROM Seats
WHERE FlightID = 1
AND SeatNumber = 'A4';

INSERT INTO Bookings
(FlightID,SeatNumber,PassengerName)
VALUES
(1,'A4','Serializable Passenger Two');

COMMIT TRANSACTION;


/*EXPECTED RESULT:

SERIALIZABLE holds the necessary locks until the transaction
finishes and prevents another transaction from changing
the protected range of data.

Session 2 waits for Session 1.

After Session 1 commits, Session 2 sees the updated seat state
and should not be allowed to book the same seat.

The application must still check SeatStatus before inserting.
*/


-- Task 8: Create clustered and non-clustered indexes
-- for available seats by flight and date.

-- Answer:

-- The composite primary key creates a unique clustered index
-- by default because no other clustered index is specified.

-- Query to find available seats by flight and date.

SELECT
    f.FlightNumber,
    f.FlightDate,
    s.SeatNumber
FROM Flights f
INNER JOIN Seats s
    ON f.FlightID = s.FlightID
WHERE f.FlightDate = '2026-12-01'
AND f.FlightID = 1
AND s.SeatStatus = 'AVAILABLE'
ORDER BY s.SeatNumber;
GO

-- Create a non-clustered index on seat status and flight ID.
-- FlightID is the leading column because the query filters
-- by flight, followed by seat status.

CREATE NONCLUSTERED INDEX IX_Seats_Flight_Status
ON Seats
(
    FlightID,
    SeatStatus
)
INCLUDE
(
    SeatNumber
);
GO

-- Create an index for flight date lookup.

CREATE NONCLUSTERED INDEX IX_Flights_Date
ON Flights
(
    FlightDate,
    FlightID
)
INCLUDE
(
    FlightNumber
);
GO


-- Task 9: Demonstrate write performance with and without an index.

-- Answer:

-- Create a separate test table.
CREATE TABLE BookingLoadTest
(
    BookingID INT IDENTITY(1,1) PRIMARY KEY,
    FlightID INT NOT NULL,
    SeatNumber VARCHAR(10) NOT NULL,
    PassengerName VARCHAR(100) NOT NULL,
    BookingDate DATETIME2 NOT NULL
);
GO

-- Measure insert performance without the additional index.

SET STATISTICS TIME ON;
SET STATISTICS IO ON;

INSERT INTO BookingLoadTest
(FlightID,SeatNumber,PassengerName,BookingDate)
SELECT
    1,
    CONCAT('S',n),
    CONCAT('Passenger ',n),
    SYSDATETIME()
FROM
(
    SELECT TOP (100000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
) AS Numbers;

SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
GO

-- Create an additional non-clustered index.

CREATE NONCLUSTERED INDEX IX_BookingLoadTest_Flight
ON BookingLoadTest(FlightID,SeatNumber)
INCLUDE(PassengerName,BookingDate);
GO

-- Clear test records.
-- DELETE maintains the index and has its own write cost.
DELETE FROM BookingLoadTest;
GO

-- Measure insert performance with the additional index.

SET STATISTICS TIME ON;
SET STATISTICS IO ON;

INSERT INTO BookingLoadTest
(FlightID,SeatNumber,PassengerName,BookingDate)
SELECT
    1,
    CONCAT('S',n),
    CONCAT('Passenger ',n),
    SYSDATETIME()
FROM
(
    SELECT TOP (100000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
) AS Numbers;

SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
GO

-- Compare execution time and logical reads.
-- The indexed version generally takes more time for inserts
-- because SQL Server must also maintain the additional index.


-- Task 10: Retry strategy for deadlock victim error 1205.

-- Answer:

-- Retry the transaction a maximum of three times.

DECLARE
    @Attempt INT = 1,
    @MaximumAttempts INT = 3,
    @Completed BIT = 0;

WHILE @Attempt <= @MaximumAttempts
AND @Completed = 0
BEGIN

    BEGIN TRY

        BEGIN TRANSACTION;

        -- Example booking operation.
        UPDATE Seats
        SET SeatStatus = 'BOOKED'
        WHERE FlightID = 2
        AND SeatNumber = 'A1'
        AND SeatStatus = 'AVAILABLE';

        IF @@ROWCOUNT = 0
            THROW 50110,'Seat is not available.',1;

        INSERT INTO Bookings
        (FlightID,SeatNumber,PassengerName)
        VALUES
        (2,'A1','Retry Passenger');

        COMMIT TRANSACTION;

        SET @Completed = 1;

        PRINT 'Booking successful.';

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 1205
        BEGIN

            PRINT 'Deadlock detected. Retry attempt '
                + CAST(@Attempt AS VARCHAR(10));

            SET @Attempt = @Attempt + 1;

            -- Small delay before retry.
            WAITFOR DELAY '00:00:02';

        END
        ELSE
        BEGIN
            THROW;
        END;

    END CATCH;

END;

IF @Completed = 0
    PRINT 'Booking failed after maximum retry attempts.';
GO


