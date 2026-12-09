USE master;
GO
IF DB_ID(N'MadbarzDW') IS NOT NULL
BEGIN
    ALTER DATABASE MadbarzDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MadbarzDW;
END
GO
CREATE DATABASE MadbarzDW;
GO
USE MadbarzDW;
GO

-- ===== ИЗМЕРЕНИЯ =====
CREATE TABLE DimDate (
    DateKey     INT PRIMARY KEY,          -- напр. 20260903
    FullDate    DATE NOT NULL,
    [Year]      INT NOT NULL,
    MonthNumber INT NOT NULL,
    MonthName   NVARCHAR(20) NOT NULL
);
CREATE TABLE DimUser (
    UserKey  INT PRIMARY KEY,
    Username NVARCHAR(50) NOT NULL,
    RoleName NVARCHAR(30) NOT NULL
);
CREATE TABLE DimSkill (
    SkillKey   INT PRIMARY KEY,
    SkillName  NVARCHAR(50) NOT NULL,
    Difficulty TINYINT NOT NULL
);
CREATE TABLE DimExercise (
    ExerciseKey  INT PRIMARY KEY,
    ExerciseName NVARCHAR(80) NOT NULL,
    Category     NVARCHAR(30) NOT NULL
);
CREATE TABLE DimLocation (
    LocationKey INT PRIMARY KEY,
    City        NVARCHAR(50) NOT NULL,
    District    NVARCHAR(50) NOT NULL
);
CREATE TABLE DimChallenge (
    ChallengeKey INT PRIMARY KEY,
    Title        NVARCHAR(100) NOT NULL,
    StartDate    DATE NOT NULL,
    EndDate      DATE NOT NULL
);

-- ===== ФАКТИ =====
CREATE TABLE FactWorkouts (
    WorkoutKey     INT PRIMARY KEY,
    DateKey        INT NOT NULL REFERENCES DimDate(DateKey),
    UserKey        INT NOT NULL REFERENCES DimUser(UserKey),
    LocationKey    INT NOT NULL REFERENCES DimLocation(LocationKey),
    DurationMin    INT NOT NULL,
    ExercisesCount INT NOT NULL
);
CREATE TABLE FactExerciseLogs (
    WorkoutKey        INT NOT NULL,
    ExerciseKey       INT NOT NULL REFERENCES DimExercise(ExerciseKey),
    DateKey           INT NOT NULL REFERENCES DimDate(DateKey),
    UserKey           INT NOT NULL REFERENCES DimUser(UserKey),
    SkillKey          INT NOT NULL REFERENCES DimSkill(SkillKey),
    LocationKey       INT NOT NULL REFERENCES DimLocation(LocationKey),
    Sets              INT NOT NULL,
    TotalReps         INT NOT NULL,   -- Sets * Reps
    TotalHoldSeconds  INT NOT NULL,   -- Sets * HoldSeconds
    PRIMARY KEY (WorkoutKey, ExerciseKey)
);
CREATE TABLE FactChallenges (
    ChallengeKey INT NOT NULL REFERENCES DimChallenge(ChallengeKey),
    UserKey      INT NOT NULL REFERENCES DimUser(UserKey),
    JoinDateKey  INT NOT NULL REFERENCES DimDate(DateKey),
    Progress     INT NOT NULL,
    TargetReps   INT NOT NULL,
    PRIMARY KEY (ChallengeKey, UserKey)
);
GO

-- ===== ЗАРЕЖДАНЕ ОТ MadbarzDB =====
-- DimDate: всички дни през 2026
;WITH d AS (
    SELECT CAST('2026-01-01' AS DATE) AS dt
    UNION ALL
    SELECT DATEADD(DAY, 1, dt) FROM d WHERE dt < '2026-12-31'
)
INSERT INTO DimDate (DateKey, FullDate, [Year], MonthNumber, MonthName)
SELECT YEAR(dt)*10000 + MONTH(dt)*100 + DAY(dt), dt, YEAR(dt), MONTH(dt), DATENAME(MONTH, dt)
FROM d
OPTION (MAXRECURSION 400);

INSERT INTO DimUser (UserKey, Username, RoleName)
SELECT u.UserId, u.Username, r.RoleName
FROM MadbarzDB.dbo.Users u JOIN MadbarzDB.dbo.Roles r ON r.RoleId = u.RoleId;

INSERT INTO DimSkill (SkillKey, SkillName, Difficulty)
SELECT SkillId, SkillName, Difficulty FROM MadbarzDB.dbo.Skills;

INSERT INTO DimExercise (ExerciseKey, ExerciseName, Category)
SELECT ExerciseId, ExerciseName, Category FROM MadbarzDB.dbo.Exercises;

INSERT INTO DimLocation (LocationKey, City, District)
SELECT LocationId, City, District FROM MadbarzDB.dbo.Locations;

INSERT INTO DimChallenge (ChallengeKey, Title, StartDate, EndDate)
SELECT ChallengeId, Title, StartDate, EndDate FROM MadbarzDB.dbo.Challenges;

INSERT INTO FactWorkouts (WorkoutKey, DateKey, UserKey, LocationKey, DurationMin, ExercisesCount)
SELECT w.WorkoutId,
       YEAR(w.WorkoutDate)*10000 + MONTH(w.WorkoutDate)*100 + DAY(w.WorkoutDate),
       w.UserId, w.LocationId, w.DurationMin,
       (SELECT COUNT(*) FROM MadbarzDB.dbo.WorkoutExercises we WHERE we.WorkoutId = w.WorkoutId)
FROM MadbarzDB.dbo.Workouts w;

INSERT INTO FactExerciseLogs (WorkoutKey, ExerciseKey, DateKey, UserKey, SkillKey, LocationKey, Sets, TotalReps, TotalHoldSeconds)
SELECT we.WorkoutId, we.ExerciseId,
       YEAR(w.WorkoutDate)*10000 + MONTH(w.WorkoutDate)*100 + DAY(w.WorkoutDate),
       w.UserId, e.SkillId, w.LocationId,
       we.Sets, we.Sets * we.Reps, we.Sets * we.HoldSeconds
FROM MadbarzDB.dbo.WorkoutExercises we
JOIN MadbarzDB.dbo.Workouts  w ON w.WorkoutId  = we.WorkoutId
JOIN MadbarzDB.dbo.Exercises e ON e.ExerciseId = we.ExerciseId;

INSERT INTO FactChallenges (ChallengeKey, UserKey, JoinDateKey, Progress, TargetReps)
SELECT cp.ChallengeId, cp.UserId,
       YEAR(cp.JoinedOn)*10000 + MONTH(cp.JoinedOn)*100 + DAY(cp.JoinedOn),
       cp.Progress, c.TargetReps
FROM MadbarzDB.dbo.ChallengeParticipants cp
JOIN MadbarzDB.dbo.Challenges c ON c.ChallengeId = cp.ChallengeId;
GO
