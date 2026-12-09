USE master;
GO
IF DB_ID(N'MadbarzDB') IS NOT NULL
BEGIN
    ALTER DATABASE MadbarzDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MadbarzDB;
END
GO
CREATE DATABASE MadbarzDB;
GO
USE MadbarzDB;
GO

-- ===== ТАБЛИЦИ =====
CREATE TABLE Roles (
    RoleId   INT IDENTITY PRIMARY KEY,
    RoleName NVARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE Users (
    UserId       INT IDENTITY PRIMARY KEY,
    RoleId       INT NOT NULL REFERENCES Roles(RoleId),
    Username     NVARCHAR(50)  NOT NULL UNIQUE,
    Email        NVARCHAR(100) NOT NULL UNIQUE,
    RegisteredOn DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Skills (
    SkillId    INT IDENTITY PRIMARY KEY,
    SkillName  NVARCHAR(50) NOT NULL UNIQUE,
    Difficulty TINYINT NOT NULL CHECK (Difficulty BETWEEN 1 AND 5)
);

CREATE TABLE Exercises (
    ExerciseId   INT IDENTITY PRIMARY KEY,
    SkillId      INT NOT NULL REFERENCES Skills(SkillId),
    ExerciseName NVARCHAR(80) NOT NULL UNIQUE,
    Category     NVARCHAR(30) NOT NULL
);

CREATE TABLE Locations (
    LocationId INT IDENTITY PRIMARY KEY,
    City       NVARCHAR(50)  NOT NULL,
    District   NVARCHAR(50)  NOT NULL,
    Equipment  NVARCHAR(200) NOT NULL
);

CREATE TABLE Workouts (
    WorkoutId   INT IDENTITY PRIMARY KEY,
    UserId      INT NOT NULL REFERENCES Users(UserId),
    LocationId  INT NOT NULL REFERENCES Locations(LocationId),
    WorkoutDate DATE NOT NULL,
    DurationMin INT  NOT NULL CHECK (DurationMin > 0)
);

CREATE TABLE WorkoutExercises (
    WorkoutId   INT NOT NULL REFERENCES Workouts(WorkoutId),
    ExerciseId  INT NOT NULL REFERENCES Exercises(ExerciseId),
    Sets        INT NOT NULL CHECK (Sets >= 0),
    Reps        INT NOT NULL CHECK (Reps >= 0),
    HoldSeconds INT NOT NULL CHECK (HoldSeconds >= 0),
    PRIMARY KEY (WorkoutId, ExerciseId)
);

CREATE TABLE Challenges (
    ChallengeId INT IDENTITY PRIMARY KEY,
    Title       NVARCHAR(100) NOT NULL,
    StartDate   DATE NOT NULL,
    EndDate     DATE NOT NULL,
    TargetReps  INT  NOT NULL CHECK (TargetReps > 0),
    CONSTRAINT CK_Challenges_Dates CHECK (EndDate >= StartDate)
);

CREATE TABLE ChallengeParticipants (
    ChallengeId INT NOT NULL REFERENCES Challenges(ChallengeId),
    UserId      INT NOT NULL REFERENCES Users(UserId),
    JoinedOn    DATE NOT NULL DEFAULT GETDATE(),
    Progress    INT  NOT NULL DEFAULT 0 CHECK (Progress >= 0),
    PRIMARY KEY (ChallengeId, UserId)
);
GO

-- ===== ФУНКЦИЯ: общо повторения на потребител =====
CREATE FUNCTION dbo.fn_TotalReps (@UserId INT)
RETURNS INT
AS
BEGIN
    RETURN ISNULL((
        SELECT SUM(we.Sets * we.Reps)
        FROM Workouts w
        JOIN WorkoutExercises we ON we.WorkoutId = w.WorkoutId
        WHERE w.UserId = @UserId), 0);
END;
GO

-- ===== ПРОЦЕДУРА: записване в предизвикателство =====
CREATE PROCEDURE dbo.usp_JoinChallenge
    @UserId INT,
    @ChallengeId INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Start DATE, @End DATE, @Today DATE = CAST(GETDATE() AS DATE);

    SELECT @Start = StartDate, @End = EndDate
    FROM Challenges WHERE ChallengeId = @ChallengeId;

    IF @Start IS NULL
        THROW 50001, N'Предизвикателството не съществува.', 1;
    IF @End < @Today
        THROW 50002, N'Предизвикателството вече е приключило.', 1;
    IF EXISTS (SELECT 1 FROM ChallengeParticipants
               WHERE ChallengeId = @ChallengeId AND UserId = @UserId)
        THROW 50003, N'Потребителят вече участва.', 1;

    INSERT INTO ChallengeParticipants (ChallengeId, UserId, JoinedOn, Progress)
    VALUES (@ChallengeId, @UserId, @Today, 0);
END;
GO

-- ===== ТРИГЕР: AFTER INSERT върху WorkoutExercises обновява прогреса =====
CREATE TRIGGER dbo.trg_WorkoutExercises_UpdateProgress
ON WorkoutExercises
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE cp
    SET cp.Progress = cp.Progress + t.Reps
    FROM ChallengeParticipants cp
    JOIN (
        SELECT w.UserId, c.ChallengeId, SUM(i.Sets * i.Reps) AS Reps
        FROM inserted i
        JOIN Workouts w   ON w.WorkoutId = i.WorkoutId
        JOIN Challenges c ON w.WorkoutDate BETWEEN c.StartDate AND c.EndDate
        GROUP BY w.UserId, c.ChallengeId
    ) t ON t.UserId = cp.UserId AND t.ChallengeId = cp.ChallengeId;
END;
GO

-- ===== ТЕСТОВИ ДАННИ =====
INSERT INTO Roles (RoleName) VALUES (N'Гост'), (N'Потребител'), (N'Модератор'), (N'Администратор');

INSERT INTO Users (RoleId, Username, Email, RegisteredOn) VALUES
(4, N'admin',   N'admin@madbarz.bg',  '2026-01-10'),
(3, N'mod_ivan',N'ivan@madbarz.bg',   '2026-02-05'),
(2, N'petar_c', N'petar@mail.bg',     '2026-03-12'),
(2, N'maria_w', N'maria@mail.bg',     '2026-04-20'),
(2, N'georgi_s',N'georgi@mail.bg',    '2026-05-15'),
(2, N'nikol_k', N'nikol@mail.bg',     '2026-06-01');

INSERT INTO Skills (SkillName, Difficulty) VALUES
(N'Muscle-up',3),(N'Handstand',3),(N'Front lever',4),(N'Planche',5);

INSERT INTO Exercises (SkillId, ExerciseName, Category) VALUES
(1, N'Pull-up',               N'Дърпане'),
(1, N'Dips',                  N'Бутане'),
(3, N'Australian pull-up',    N'Дърпане'),
(2, N'Pike push-up',          N'Бутане'),
(2, N'Wall handstand hold',   N'Задържане'),
(3, N'Tuck front lever',      N'Задържане'),
(4, N'Pseudo planche push-up',N'Бутане'),
(4, N'Planche lean',          N'Задържане'),
(1, N'Muscle-up negative',    N'Дърпане'),
(4, N'Push-up',               N'Бутане');

INSERT INTO Locations (City, District, Equipment) VALUES
(N'София', N'Люлин',          N'Лостове, успоредка, шведска стена'),
(N'Пловдив', N'Тракия',       N'Лостове, успоредка'),
(N'Варна', N'Младост',        N'Лостове, халки, успоредка'),
(N'София', N'Студентски град',N'Лостове, шведска стена');

INSERT INTO Challenges (Title, StartDate, EndDate, TargetReps) VALUES
(N'Септемврийски старт',      '2026-09-01','2026-09-30',150),
(N'Октомврийска сила',        '2026-10-01','2026-10-31',200),
(N'Зимен финал',              '2026-11-01','2026-12-31',250);

-- участници (Progress се попълва автоматично от тригера)
INSERT INTO ChallengeParticipants (ChallengeId, UserId, JoinedOn) VALUES
(1,3,'2026-08-30'),(1,4,'2026-08-30'),(1,5,'2026-08-31'),
(2,3,'2026-09-28'),(2,4,'2026-09-29'),(2,6,'2026-09-30'),
(3,3,'2026-10-29'),(3,4,'2026-10-30'),(3,5,'2026-10-31'),(3,6,'2026-10-31');

INSERT INTO Workouts (UserId, LocationId, WorkoutDate, DurationMin) VALUES
(3,1,'2026-09-03',60),(3,1,'2026-09-10',55),(4,2,'2026-09-05',70),
(4,2,'2026-09-19',65),(5,3,'2026-09-12',50),(5,3,'2026-10-02',60),
(3,4,'2026-10-08',45),(4,1,'2026-10-15',75),(6,2,'2026-10-20',55),
(6,3,'2026-10-27',40),(3,1,'2026-11-04',60),(4,4,'2026-11-12',70),
(5,2,'2026-11-18',50),(2,1,'2026-11-25',45);

INSERT INTO WorkoutExercises (WorkoutId, ExerciseId, Sets, Reps, HoldSeconds) VALUES
(1,1,4,8,0),(1,2,4,10,0),
(2,1,5,6,0),(2,9,3,3,0),
(3,4,4,8,0),(3,5,3,0,30),
(4,5,4,0,40),(4,4,5,8,0),
(5,3,4,10,0),(5,6,3,0,10),
(6,3,4,12,0),(6,6,4,0,12),
(7,1,4,10,0),(7,10,3,15,0),
(8,7,4,8,0),(8,8,3,0,15),
(9,10,4,20,0),(9,2,3,12,0),
(10,1,3,8,0),(10,3,3,10,0),
(11,9,4,3,0),(11,1,4,9,0),
(12,5,4,0,45),(12,4,4,10,0),
(13,6,4,0,15),(13,3,4,12,0),
(14,10,3,20,0),(14,2,3,10,0);
GO