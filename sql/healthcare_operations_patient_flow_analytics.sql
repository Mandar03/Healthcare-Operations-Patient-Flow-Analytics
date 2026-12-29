
-- Healthcare Operations & Patient Flow Analytics
-- Step 1: Create the project database

IF DB_ID('HealthcareAnalyticsDB') IS NULL
BEGIN
    CREATE DATABASE HealthcareAnalyticsDB;
END;
GO

USE HealthcareAnalyticsDB;
GO

SELECT
    DB_NAME() AS CurrentDatabase,
    GETDATE() AS DatabaseSetupTime;
GO





USE HealthcareAnalyticsDB;
GO


-- Inventory all imported user tables and their row counts
SELECT
    s.name AS SchemaName,
    t.name AS TableName,
    SUM(
        CASE
            WHEN p.index_id IN (0, 1) THEN p.rows
            ELSE 0
        END
    ) AS [TotalRows]
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
LEFT JOIN sys.partitions AS p
    ON t.object_id = p.object_id
GROUP BY
    s.name,
    t.name
ORDER BY
    t.name;
GO



USE HealthcareAnalyticsDB;
GO

SELECT
    t.name AS TableName,
    c.column_id AS ColumnNumber,
    c.name AS ColumnName,
    TYPE_NAME(c.user_type_id) AS DataType,
    c.is_nullable AS AllowsNulls
FROM sys.tables AS t
INNER JOIN sys.columns AS c
    ON t.object_id = c.object_id
WHERE
       t.name LIKE '%Appointments%'
    OR t.name LIKE '%Departments%'
    OR t.name LIKE '%Doctors%'
    OR t.name LIKE '%Hospitals%'
    OR t.name LIKE '%BedOccupancy%'
ORDER BY
    t.name,
    c.column_id;
GO



USE HealthcareAnalyticsDB;
GO

SELECT 'Appointments' AS Dataset, COUNT_BIG(*) AS TotalRows
FROM dbo.Healthcare_AppointmentsClean_Cleaned

UNION ALL

SELECT 'BedOccupancy', COUNT_BIG(*)
FROM dbo.Healthcare_BedOccupancyClean_Cleaned

UNION ALL

SELECT 'Departments', COUNT_BIG(*)
FROM dbo.Healthcare_Healthcare_DepartmentsClean_Cle_Cleaned

UNION ALL

SELECT 'Doctors', COUNT_BIG(*)
FROM dbo.Healthcare_DoctorsClean_Cleaned

UNION ALL

SELECT 'Hospitals', COUNT_BIG(*)
FROM dbo.Healthcare_HospitalsClean_Cleaned;
GO





USE HealthcareAnalyticsDB;
GO

-- Check total appointments, unique IDs, and missing IDs
SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT AppointmentID) AS UniqueAppointmentIDs,
    SUM(
        CASE
            WHEN AppointmentID IS NULL THEN 1
            ELSE 0
        END
    ) AS MissingAppointmentIDs
FROM dbo.Healthcare_AppointmentsClean_Cleaned;
GO

-- Identify duplicate appointment IDs, if any
SELECT
    AppointmentID,
    COUNT(*) AS DuplicateCount
FROM dbo.Healthcare_AppointmentsClean_Cleaned
GROUP BY AppointmentID
HAVING COUNT(*) > 1;
GO




SELECT
    AppointmentStatus,
    COUNT(*) AS AppointmentCount,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS PercentageOfAppointments
FROM dbo.Healthcare_AppointmentsClean_Cleaned
GROUP BY AppointmentStatus
ORDER BY AppointmentCount DESC;
GO






SELECT
    SUM(CASE WHEN PatientID IS NULL THEN 1 ELSE 0 END)
        AS MissingPatientID,
    SUM(CASE WHEN DepartmentID IS NULL THEN 1 ELSE 0 END)
        AS MissingDepartmentID,
    SUM(CASE WHEN DoctorID IS NULL THEN 1 ELSE 0 END)
        AS MissingDoctorID,
    SUM(CASE WHEN HospitalID IS NULL THEN 1 ELSE 0 END)
        AS MissingHospitalID,
    SUM(CASE WHEN CheckInTime IS NULL THEN 1 ELSE 0 END)
        AS MissingCheckInTime,
    SUM(CASE WHEN ConsultationStartTime IS NULL THEN 1 ELSE 0 END)
        AS MissingConsultationStartTime,
    SUM(
        CASE
            WHEN CheckInTime IS NOT NULL
             AND ConsultationStartTime IS NOT NULL
             AND ConsultationStartTime < CheckInTime
            THEN 1
            ELSE 0
        END
    ) AS InvalidTimeOrder
FROM dbo.Healthcare_AppointmentsClean_Cleaned;
GO





USE HealthcareAnalyticsDB;
GO

WITH AppointmentSummary AS (
    SELECT
        COUNT(*) AS TotalAppointments,

        SUM(CASE
            WHEN AppointmentStatus = 'Completed' THEN 1
            ELSE 0
        END) AS CompletedAppointments,

        SUM(CASE
            WHEN AppointmentStatus = 'No-show' THEN 1
            ELSE 0
        END) AS NoShowAppointments,

        SUM(CASE
            WHEN AppointmentStatus = 'Cancelled' THEN 1
            ELSE 0
        END) AS CancelledAppointments,

        SUM(CASE
            WHEN AppointmentStatus = 'Completed'
             AND CheckInTime IS NOT NULL
             AND ConsultationStartTime IS NOT NULL
             AND ConsultationStartTime >= CheckInTime
            THEN 1
            ELSE 0
        END) AS ValidCompletedVisits,

        AVG(CASE
            WHEN AppointmentStatus = 'Completed'
             AND CheckInTime IS NOT NULL
             AND ConsultationStartTime IS NOT NULL
             AND ConsultationStartTime >= CheckInTime
            THEN DATEDIFF(
                MINUTE,
                CheckInTime,
                ConsultationStartTime
            ) * 1.0
            ELSE NULL
        END) AS AverageWaitingMinutes,

        SUM(CASE
            WHEN AppointmentStatus = 'Completed'
             AND CheckInTime IS NOT NULL
             AND ConsultationStartTime IS NOT NULL
             AND ConsultationStartTime >= CheckInTime
             AND DATEDIFF(
                 MINUTE,
                 CheckInTime,
                 ConsultationStartTime
             ) > 30
            THEN 1
            ELSE 0
        END) AS VisitsWaitingOver30Minutes

    FROM dbo.Healthcare_AppointmentsClean_Cleaned
)
SELECT
    TotalAppointments,
    CompletedAppointments,
    NoShowAppointments,
    CancelledAppointments,

    CAST(
        100.0 * NoShowAppointments /
        NULLIF(TotalAppointments - CancelledAppointments, 0)
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    CAST(
        100.0 * CancelledAppointments /
        NULLIF(TotalAppointments, 0)
        AS DECIMAL(5,2)
    ) AS CancellationRatePercent,

    ValidCompletedVisits,

    CAST(AverageWaitingMinutes AS DECIMAL(10,2))
        AS AverageWaitingMinutes,

    VisitsWaitingOver30Minutes,

    CAST(
        100.0 * VisitsWaitingOver30Minutes /
        NULLIF(ValidCompletedVisits, 0)
        AS DECIMAL(5,2)
    ) AS LongWaitRatePercent

FROM AppointmentSummary;
GO





USE HealthcareAnalyticsDB;
GO

SELECT
    d.DepartmentID,
    d.DepartmentName,

    COUNT(a.AppointmentID) AS TotalAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed' THEN 1
        ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'No-show' THEN 1
        ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Cancelled' THEN 1
        ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN a.AppointmentStatus = 'No-show' THEN 1
            ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN a.AppointmentStatus <> 'Cancelled' THEN 1
                ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    COUNT(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
        THEN 1
    END) AS ValidCompletedVisits,

    CAST(
        AVG(CASE
            WHEN a.AppointmentStatus = 'Completed'
             AND a.CheckInTime IS NOT NULL
             AND a.ConsultationStartTime IS NOT NULL
             AND a.ConsultationStartTime >= a.CheckInTime
            THEN DATEDIFF(
                SECOND,
                a.CheckInTime,
                a.ConsultationStartTime
            ) / 60.0
        END)
        AS DECIMAL(10,2)
    ) AS AverageWaitingMinutes

FROM dbo.Healthcare_Healthcare_DepartmentsClean_Cle_Cleaned AS d
LEFT JOIN dbo.Healthcare_AppointmentsClean_Cleaned AS a
    ON d.DepartmentID = a.DepartmentID

GROUP BY
    d.DepartmentID,
    d.DepartmentName

ORDER BY
    TotalAppointments DESC;
GO




USE HealthcareAnalyticsDB;
GO

SELECT
    h.HospitalID,
    h.HospitalName,
    h.City,

    COUNT(a.AppointmentID) AS TotalAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed' THEN 1
        ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'No-show' THEN 1
        ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Cancelled' THEN 1
        ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN a.AppointmentStatus = 'No-show' THEN 1
            ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN a.AppointmentStatus <> 'Cancelled' THEN 1
                ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    COUNT(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
        THEN 1
    END) AS ValidCompletedVisits,

    CAST(
        AVG(CASE
            WHEN a.AppointmentStatus = 'Completed'
             AND a.CheckInTime IS NOT NULL
             AND a.ConsultationStartTime IS NOT NULL
             AND a.ConsultationStartTime >= a.CheckInTime
            THEN DATEDIFF(
                SECOND,
                a.CheckInTime,
                a.ConsultationStartTime
            ) / 60.0
        END)
        AS DECIMAL(10,2)
    ) AS AverageWaitingMinutes

FROM dbo.Healthcare_HospitalsClean_Cleaned AS h
LEFT JOIN dbo.Healthcare_AppointmentsClean_Cleaned AS a
    ON h.HospitalID = a.HospitalID

GROUP BY
    h.HospitalID,
    h.HospitalName,
    h.City

ORDER BY
    TotalAppointments DESC;
GO




USE HealthcareAnalyticsDB;
GO

SELECT
    h.HospitalID,
    h.HospitalName,
    h.City,

    COUNT(a.AppointmentID) AS TotalAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
        THEN 1 ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'No-show'
        THEN 1 ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Cancelled'
        THEN 1 ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN a.AppointmentStatus = 'No-show'
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN a.AppointmentStatus <> 'Cancelled'
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    COUNT(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
        THEN 1
    END) AS ValidCompletedVisits,

    CAST(
        AVG(CASE
            WHEN a.AppointmentStatus = 'Completed'
             AND a.CheckInTime IS NOT NULL
             AND a.ConsultationStartTime IS NOT NULL
             AND a.ConsultationStartTime >= a.CheckInTime
            THEN DATEDIFF(
                SECOND,
                a.CheckInTime,
                a.ConsultationStartTime
            ) / 60.0
        END)
        AS DECIMAL(10,2)
    ) AS AverageWaitingMinutes

FROM dbo.Healthcare_HospitalsClean_Cleaned AS h
LEFT JOIN dbo.Healthcare_AppointmentsClean_Cleaned AS a
    ON h.HospitalID = a.HospitalID

GROUP BY
    h.HospitalID,
    h.HospitalName,
    h.City

ORDER BY
    TotalAppointments DESC;
GO




USE HealthcareAnalyticsDB;
GO

SELECT
    h.HospitalID,
    h.HospitalName,
    h.City,

    COUNT(*) AS TotalBedSnapshots,

    SUM(b.AvailableBeds) AS TotalAvailableBedSnapshotCount,
    SUM(b.OccupiedBeds) AS TotalOccupiedBedSnapshotCount,

    CAST(
        100.0 * SUM(b.OccupiedBeds)
        / NULLIF(SUM(b.AvailableBeds), 0)
        AS DECIMAL(6,2)
    ) AS OverallBedOccupancyPercent,

    CAST(
        AVG(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS AverageSnapshotOccupancyPercent,

    CAST(
        MAX(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS PeakSnapshotOccupancyPercent,

    SUM(CASE
        WHEN 100.0 * b.OccupiedBeds
             / NULLIF(b.AvailableBeds, 0) >= 85
        THEN 1 ELSE 0
    END) AS SnapshotsAtOrAbove85Percent

FROM dbo.Healthcare_BedOccupancyClean_Cleaned AS b
INNER JOIN dbo.Healthcare_HospitalsClean_Cleaned AS h
    ON b.HospitalID = h.HospitalID

GROUP BY
    h.HospitalID,
    h.HospitalName,
    h.City

ORDER BY
    OverallBedOccupancyPercent DESC;
GO



USE HealthcareAnalyticsDB;
GO

SELECT
    b.DepartmentID,
    d.DepartmentName,

    COUNT(*) AS TotalSnapshots,

    SUM(b.AvailableBeds) AS AvailableBedSnapshots,
    SUM(b.OccupiedBeds) AS OccupiedBedSnapshots,

    CAST(
        100.0 * SUM(b.OccupiedBeds)
        / NULLIF(SUM(b.AvailableBeds), 0)
        AS DECIMAL(6,2)
    ) AS WeightedOccupancyPercent,

    CAST(
        AVG(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS AverageSnapshotOccupancyPercent,

    CAST(
        MAX(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS PeakOccupancyPercent,

    SUM(CASE
        WHEN 100.0 * b.OccupiedBeds
             / NULLIF(b.AvailableBeds, 0) >= 85
        THEN 1 ELSE 0
    END) AS SnapshotsAtOrAbove85Percent

FROM dbo.Healthcare_BedOccupancyClean_Cleaned AS b
LEFT JOIN dbo.Healthcare_Healthcare_DepartmentsClean_Cle_Cleaned AS d
    ON b.DepartmentID = d.DepartmentID

GROUP BY
    b.DepartmentID,
    d.DepartmentName

ORDER BY
    WeightedOccupancyPercent DESC;
GO



USE HealthcareAnalyticsDB;
GO

SELECT
    b.SnapshotDate,

    COUNT(*) AS DepartmentHospitalSnapshots,

    SUM(b.AvailableBeds) AS TotalAvailableBeds,
    SUM(b.OccupiedBeds) AS TotalOccupiedBeds,

    CAST(
        100.0 * SUM(b.OccupiedBeds)
        / NULLIF(SUM(b.AvailableBeds), 0)
        AS DECIMAL(6,2)
    ) AS DailyWeightedOccupancyPercent,

    CAST(
        AVG(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS AverageSnapshotOccupancyPercent,

    MAX(
        CAST(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
            AS DECIMAL(6,2)
        )
    ) AS HighestDepartmentOccupancyPercent,

    SUM(CASE
        WHEN 100.0 * b.OccupiedBeds
             / NULLIF(b.AvailableBeds, 0) >= 85
        THEN 1 ELSE 0
    END) AS SnapshotsAtOrAbove85Percent

FROM dbo.Healthcare_BedOccupancyClean_Cleaned AS b
GROUP BY b.SnapshotDate
ORDER BY b.SnapshotDate;
GO


USE HealthcareAnalyticsDB;
GO

SELECT TOP (10)
    SnapshotDate,
    SUM(AvailableBeds) AS TotalAvailableBeds,
    SUM(OccupiedBeds) AS TotalOccupiedBeds,

    CAST(
        100.0 * SUM(OccupiedBeds)
        / NULLIF(SUM(AvailableBeds), 0)
        AS DECIMAL(6,2)
    ) AS DailyWeightedOccupancyPercent

FROM dbo.Healthcare_BedOccupancyClean_Cleaned
GROUP BY SnapshotDate
ORDER BY
    DailyWeightedOccupancyPercent DESC,
    SnapshotDate;
GO



USE HealthcareAnalyticsDB;
GO

SELECT
    DATEFROMPARTS(
        YEAR(AppointmentDate),
        MONTH(AppointmentDate),
        1
    ) AS AppointmentMonth,

    COUNT(*) AS TotalAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'Completed'
        THEN 1 ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'No-show'
        THEN 1 ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'Cancelled'
        THEN 1 ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN AppointmentStatus = 'No-show'
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN AppointmentStatus <> 'Cancelled'
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent

FROM dbo.Healthcare_AppointmentsClean_Cleaned
GROUP BY
    YEAR(AppointmentDate),
    MONTH(AppointmentDate)
ORDER BY
    AppointmentMonth;
GO



USE HealthcareAnalyticsDB;
GO

-- Set Monday as the first day of the week
SET DATEFIRST 1;

SELECT
    DATEPART(WEEKDAY, AppointmentDate) AS WeekdayNumber,
    DATENAME(WEEKDAY, AppointmentDate) AS WeekdayName,

    COUNT(*) AS TotalAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'Completed'
        THEN 1 ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'No-show'
        THEN 1 ELSE 0
    END) AS NoShowAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN AppointmentStatus = 'No-show'
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN AppointmentStatus <> 'Cancelled'
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent

FROM dbo.Healthcare_AppointmentsClean_Cleaned
GROUP BY
    DATEPART(WEEKDAY, AppointmentDate),
    DATENAME(WEEKDAY, AppointmentDate)
ORDER BY
    WeekdayNumber;
GO





USE HealthcareAnalyticsDB;
GO

CREATE OR ALTER VIEW dbo.vw_AppointmentKPI
AS
SELECT
    COUNT(*) AS TotalAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'Completed'
        THEN 1 ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'No-show'
        THEN 1 ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN AppointmentStatus = 'Cancelled'
        THEN 1 ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN AppointmentStatus = 'No-show'
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN AppointmentStatus <> 'Cancelled'
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    CAST(
        100.0 * SUM(CASE
            WHEN AppointmentStatus = 'Cancelled'
            THEN 1 ELSE 0
        END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(5,2)
    ) AS CancellationRatePercent,

    SUM(CASE
        WHEN AppointmentStatus = 'Completed'
         AND CheckInTime IS NOT NULL
         AND ConsultationStartTime IS NOT NULL
         AND ConsultationStartTime >= CheckInTime
        THEN 1 ELSE 0
    END) AS ValidCompletedVisits,

    CAST(
        AVG(CASE
            WHEN AppointmentStatus = 'Completed'
             AND CheckInTime IS NOT NULL
             AND ConsultationStartTime IS NOT NULL
             AND ConsultationStartTime >= CheckInTime
            THEN DATEDIFF(
                SECOND, CheckInTime, ConsultationStartTime
            ) / 60.0
        END)
        AS DECIMAL(10,2)
    ) AS AverageWaitingMinutes,

    SUM(CASE
        WHEN AppointmentStatus = 'Completed'
         AND CheckInTime IS NOT NULL
         AND ConsultationStartTime IS NOT NULL
         AND ConsultationStartTime >= CheckInTime
         AND DATEDIFF(
             SECOND, CheckInTime, ConsultationStartTime
         ) > 1800
        THEN 1 ELSE 0
    END) AS VisitsWaitingOver30Minutes

FROM dbo.Healthcare_AppointmentsClean_Cleaned;
GO



SELECT *
FROM dbo.vw_AppointmentKPI;
GO



USE HealthcareAnalyticsDB;
GO

CREATE OR ALTER VIEW dbo.vw_DepartmentPerformance
AS
SELECT
    d.DepartmentID,
    d.DepartmentName,

    COUNT(a.AppointmentID) AS TotalAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
        THEN 1 ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'No-show'
        THEN 1 ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Cancelled'
        THEN 1 ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN a.AppointmentStatus = 'No-show'
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN a.AppointmentStatus <> 'Cancelled'
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
        THEN 1 ELSE 0
    END) AS ValidCompletedVisits,

    CAST(
        AVG(CASE
            WHEN a.AppointmentStatus = 'Completed'
             AND a.CheckInTime IS NOT NULL
             AND a.ConsultationStartTime IS NOT NULL
             AND a.ConsultationStartTime >= a.CheckInTime
            THEN DATEDIFF(
                SECOND,
                a.CheckInTime,
                a.ConsultationStartTime
            ) / 60.0
        END)
        AS DECIMAL(10,2)
    ) AS AverageWaitingMinutes,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
         AND DATEDIFF(
             SECOND,
             a.CheckInTime,
             a.ConsultationStartTime
         ) > 1800
        THEN 1 ELSE 0
    END) AS VisitsWaitingOver30Minutes

FROM dbo.Healthcare_Healthcare_DepartmentsClean_Cle_Cleaned AS d
LEFT JOIN dbo.Healthcare_AppointmentsClean_Cleaned AS a
    ON d.DepartmentID = a.DepartmentID

GROUP BY
    d.DepartmentID,
    d.DepartmentName;
GO




SELECT *
FROM dbo.vw_DepartmentPerformance
ORDER BY TotalAppointments DESC;
GO






USE HealthcareAnalyticsDB;
GO

CREATE OR ALTER VIEW dbo.vw_HospitalPerformance
AS
SELECT
    h.HospitalID,
    h.HospitalName,
    h.City,

    COUNT(a.AppointmentID) AS TotalAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
        THEN 1 ELSE 0
    END) AS CompletedAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'No-show'
        THEN 1 ELSE 0
    END) AS NoShowAppointments,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Cancelled'
        THEN 1 ELSE 0
    END) AS CancelledAppointments,

    CAST(
        100.0 * SUM(CASE
            WHEN a.AppointmentStatus = 'No-show'
            THEN 1 ELSE 0
        END)
        / NULLIF(
            SUM(CASE
                WHEN a.AppointmentStatus <> 'Cancelled'
                THEN 1 ELSE 0
            END), 0
        )
        AS DECIMAL(5,2)
    ) AS NoShowRatePercent,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
        THEN 1 ELSE 0
    END) AS ValidCompletedVisits,

    CAST(
        AVG(CASE
            WHEN a.AppointmentStatus = 'Completed'
             AND a.CheckInTime IS NOT NULL
             AND a.ConsultationStartTime IS NOT NULL
             AND a.ConsultationStartTime >= a.CheckInTime
            THEN DATEDIFF(
                SECOND,
                a.CheckInTime,
                a.ConsultationStartTime
            ) / 60.0
        END)
        AS DECIMAL(10,2)
    ) AS AverageWaitingMinutes,

    SUM(CASE
        WHEN a.AppointmentStatus = 'Completed'
         AND a.CheckInTime IS NOT NULL
         AND a.ConsultationStartTime IS NOT NULL
         AND a.ConsultationStartTime >= a.CheckInTime
         AND DATEDIFF(
             SECOND,
             a.CheckInTime,
             a.ConsultationStartTime
         ) > 1800
        THEN 1 ELSE 0
    END) AS VisitsWaitingOver30Minutes

FROM dbo.Healthcare_HospitalsClean_Cleaned AS h
LEFT JOIN dbo.Healthcare_AppointmentsClean_Cleaned AS a
    ON h.HospitalID = a.HospitalID

GROUP BY
    h.HospitalID,
    h.HospitalName,
    h.City;
GO



SELECT *
FROM dbo.vw_HospitalPerformance
ORDER BY TotalAppointments DESC;
GO




USE HealthcareAnalyticsDB;
GO

CREATE OR ALTER VIEW dbo.vw_DailyBedOccupancy
AS
SELECT
    b.SnapshotDate,

    COUNT(*) AS DepartmentHospitalSnapshots,

    SUM(b.AvailableBeds) AS TotalAvailableBeds,
    SUM(b.OccupiedBeds) AS TotalOccupiedBeds,

    CAST(
        100.0 * SUM(b.OccupiedBeds)
        / NULLIF(SUM(b.AvailableBeds), 0)
        AS DECIMAL(6,2)
    ) AS DailyWeightedOccupancyPercent,

    CAST(
        AVG(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS AverageSnapshotOccupancyPercent,

    CAST(
        MAX(
            100.0 * b.OccupiedBeds
            / NULLIF(b.AvailableBeds, 0)
        )
        AS DECIMAL(6,2)
    ) AS HighestDepartmentOccupancyPercent,

    SUM(CASE
        WHEN 100.0 * b.OccupiedBeds
             / NULLIF(b.AvailableBeds, 0) >= 85
        THEN 1 ELSE 0
    END) AS SnapshotsAtOrAbove85Percent

FROM dbo.Healthcare_BedOccupancyClean_Cleaned AS b
GROUP BY b.SnapshotDate;
GO



SELECT TOP (10) *
FROM dbo.vw_DailyBedOccupancy
ORDER BY SnapshotDate;
GO



SELECT
    COUNT(*) AS TotalSnapshotDates,
    MIN(SnapshotDate) AS FirstSnapshotDate,
    MAX(SnapshotDate) AS LastSnapshotDate,
    MIN(DepartmentHospitalSnapshots) AS MinimumSnapshotsPerDate,
    MAX(DepartmentHospitalSnapshots) AS MaximumSnapshotsPerDate
FROM dbo.vw_DailyBedOccupancy;
GO







USE HealthcareAnalyticsDB;
GO

-- 1. Overall appointment KPIs
SELECT *
FROM dbo.vw_AppointmentKPI;
GO

-- 2. Department totals
SELECT
    COUNT(*) AS DepartmentCount,
    SUM(TotalAppointments) AS TotalAppointments,
    SUM(ValidCompletedVisits) AS ValidCompletedVisits,
    SUM(VisitsWaitingOver30Minutes) AS VisitsWaitingOver30Minutes
FROM dbo.vw_DepartmentPerformance;
GO

-- 3. Hospital totals
SELECT
    COUNT(*) AS HospitalCount,
    SUM(TotalAppointments) AS TotalAppointments,
    SUM(ValidCompletedVisits) AS ValidCompletedVisits,
    SUM(VisitsWaitingOver30Minutes) AS VisitsWaitingOver30Minutes
FROM dbo.vw_HospitalPerformance;
GO

-- 4. Bed occupancy summary
SELECT
    COUNT(*) AS TotalSnapshotDates,
    SUM(DepartmentHospitalSnapshots) AS TotalBedSnapshots,
    MIN(DailyWeightedOccupancyPercent) AS LowestDailyOccupancyPercent,
    MAX(DailyWeightedOccupancyPercent) AS HighestDailyOccupancyPercent,
    SUM(SnapshotsAtOrAbove85Percent) AS TotalSnapshotsAtOrAbove85Percent
FROM dbo.vw_DailyBedOccupancy;
GO

