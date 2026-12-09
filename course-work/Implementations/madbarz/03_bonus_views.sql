USE MadbarzDB;
GO
CREATE VIEW dbo.vw_UserSummary AS
SELECT u.UserId, u.Username,
       (SELECT COUNT(*) FROM Workouts w WHERE w.UserId = u.UserId) AS WorkoutsCount,
       dbo.fn_TotalReps(u.UserId) AS TotalReps
FROM Users u;
GO
CREATE VIEW dbo.vw_ChallengeProgress AS
SELECT c.Title, u.Username, cp.Progress, c.TargetReps,
       CAST(100.0 * cp.Progress / c.TargetReps AS DECIMAL(5,1)) AS ProgressPct
FROM ChallengeParticipants cp
JOIN Challenges c ON c.ChallengeId = cp.ChallengeId
JOIN Users u      ON u.UserId      = cp.UserId;
GO
SELECT * FROM vw_UserSummary;
SELECT * FROM vw_ChallengeProgress ORDER BY ProgressPct DESC;