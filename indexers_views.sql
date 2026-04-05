
--  INDEXES 


-- Students
CREATE NONCLUSTERED INDEX IX_Students_Name     ON Training.Students (LastName, FirstName);
CREATE NONCLUSTERED INDEX IX_Students_Email    ON Training.Students (Email);
CREATE NONCLUSTERED INDEX IX_Students_IntakeID ON Training.Students (IntakeID);
CREATE NONCLUSTERED INDEX IX_Students_BranchID ON Training.Students (BranchID);
CREATE NONCLUSTERED INDEX IX_Students_TrackID  ON Training.Students (TrackID);

-- Instructors
CREATE NONCLUSTERED INDEX IX_Instructors_Email ON Training.Instructors (Email);
CREATE NONCLUSTERED INDEX IX_Instructors_Name  ON Training.Instructors (LastName, FirstName);

-- Classes
CREATE NONCLUSTERED INDEX IX_Classes_Instructor ON Training.Classes (InstructorID);
CREATE NONCLUSTERED INDEX IX_Classes_Course     ON Training.Classes (CourseID);
CREATE NONCLUSTERED INDEX IX_Classes_Intake     ON Training.Classes (IntakeID);

-- Questions (filtered: active only)
CREATE NONCLUSTERED INDEX IX_Questions_Course_Type
    ON Exam.Questions (CourseID, QuestionType)
    INCLUDE (Difficulty, IsActive)
    WHERE IsActive = 1;

CREATE NONCLUSTERED INDEX IX_Questions_Type ON Exam.Questions (QuestionType);

-- Choices
CREATE NONCLUSTERED INDEX IX_Choices_Question ON Exam.QuestionChoices (QuestionID) INCLUDE (ChoiceText, IsCorrect, ChoiceOrder);

-- Exams
CREATE NONCLUSTERED INDEX IX_Exams_Class ON Exam.Exams (ClassID);
CREATE NONCLUSTERED INDEX IX_Exams_Date  ON Exam.Exams (ExamDate);
CREATE NONCLUSTERED INDEX IX_Exams_Published ON Exam.Exams (IsPublished, ExamDate) WHERE IsPublished = 1;

-- ExamQuestions
CREATE NONCLUSTERED INDEX IX_EQ_ExamID    ON Exam.ExamQuestions (ExamID);
CREATE NONCLUSTERED INDEX IX_EQ_QuestionID ON Exam.ExamQuestions (QuestionID);

-- StudentExamAssignments
CREATE NONCLUSTERED INDEX IX_SEA_ExamID    ON Exam.StudentExamAssignments (ExamID);
CREATE NONCLUSTERED INDEX IX_SEA_StudentID ON Exam.StudentExamAssignments (StudentID);
CREATE NONCLUSTERED INDEX IX_SEA_Active    ON Exam.StudentExamAssignments (StudentID, IsCompleted) WHERE IsCompleted = 0;

-- StudentAnswers
CREATE NONCLUSTERED INDEX IX_SA_Assignment ON Exam.StudentAnswers (AssignmentID);
CREATE NONCLUSTERED INDEX IX_SA_Pending    ON Exam.StudentAnswers (IsCorrect) WHERE IsCorrect IS NULL;

-- AuditLog
CREATE NONCLUSTERED INDEX IX_Audit_Date   ON Security.AuditLog (LogDate);
CREATE NONCLUSTERED INDEX IX_Audit_UserID ON Security.AuditLog (UserID, LogDate);

-- SystemUsers
CREATE NONCLUSTERED INDEX IX_SysUsers_Type ON Security.SystemUsers (UserType) WHERE IsActive = 1;
GO


-- ============================================================
--                         VIEWS
-- ============================================================

------------------------------------------------------------
--      Student full profile
------------------------------------------------------------
CREATE OR ALTER VIEW Training.vw_StudentDetails
AS
SELECT
    s.StudentID, s.FirstName, s.LastName,
    s.FirstName + ' ' + s.LastName AS FullName,
    s.Email, s.Phone, s.DateOfBirth, s.NationalID,
    s.IntakeID,  i.IntakeName,
    s.BranchID,  b.BranchName,
    s.TrackID,   t.TrackName,
    s.IsActive,  s.CreatedDate
FROM Training.Students  s
JOIN Training.Intakes   i ON s.IntakeID = i.IntakeID
JOIN Training.Branches  b ON s.BranchID = b.BranchID
JOIN Training.Tracks    t ON s.TrackID  = t.TrackID;
GO

------------------------------------------------------------
--      Instructor → class → course mapping
------------------------------------------------------------
CREATE OR ALTER VIEW Training.vw_InstructorClasses
AS
SELECT
    cl.ClassID,
    ins.InstructorID,
    ins.FirstName + ' ' + ins.LastName AS InstructorName,
    ins.Email   AS InstructorEmail,
    c.CourseID, c.CourseName, c.MaxDegree, c.MinDegree,
    it.IntakeID, it.IntakeName,
    b.BranchID,  b.BranchName,
    t.TrackID,   t.TrackName,
    cl.AcademicYear, cl.IsActive
FROM Training.Classes     cl
JOIN Training.Instructors ins ON cl.InstructorID = ins.InstructorID
JOIN Training.Courses     c   ON cl.CourseID     = c.CourseID
JOIN Training.Intakes     it  ON cl.IntakeID     = it.IntakeID
JOIN Training.Branches    b   ON cl.BranchID     = b.BranchID
JOIN Training.Tracks      t   ON cl.TrackID      = t.TrackID;
GO

------------------------------------------------------------
--      Exam details (full context)
------------------------------------------------------------
CREATE OR ALTER VIEW Exam.vw_ExamDetails
AS
SELECT
    e.ExamID, e.ExamTitle, e.ExamType,
    ic.ClassID, ic.InstructorName, ic.InstructorEmail,
    ic.CourseID, ic.CourseName, ic.MaxDegree AS CourseMaxDegree,
    e.TotalDegree,
    ic.IntakeID, ic.IntakeName,
    ic.BranchID, ic.BranchName,
    ic.TrackID,  ic.TrackName,
    ic.AcademicYear,
    e.ExamDate, e.StartTime, e.EndTime, e.TotalTimeMinutes,
    e.AllowanceOptions, e.IsPublished,
    (SELECT COUNT(*) FROM Exam.ExamQuestions eq WHERE eq.ExamID = e.ExamID) AS QuestionCount
FROM Exam.Exams e
JOIN Training.vw_InstructorClasses ic ON e.ClassID = ic.ClassID;
GO

------------------------------------------------------------
--     Full question pool with choices count
------------------------------------------------------------
CREATE OR ALTER VIEW Exam.vw_QuestionPool
AS
SELECT
    q.QuestionID, q.CourseID, c.CourseName,
    q.QuestionText, q.QuestionType,
    CASE q.Difficulty WHEN 1 THEN 'Easy' WHEN 2 THEN 'Medium' WHEN 3 THEN 'Hard' END AS DifficultyLevel,
    q.Difficulty,
    q.CorrectAnswer,
    q.CreatedByInstructor,
    i.FirstName + ' ' + i.LastName AS CreatedBy,
    q.IsActive, q.CreatedDate,
    (SELECT COUNT(*) FROM Exam.QuestionChoices qc WHERE qc.QuestionID = q.QuestionID) AS ChoiceCount
FROM Exam.Questions      q
JOIN Training.Courses    c ON q.CourseID            = c.CourseID
JOIN Training.Instructors i ON q.CreatedByInstructor = i.InstructorID;
GO

------------------------------------------------------------
--      Student exam results
------------------------------------------------------------
CREATE OR ALTER VIEW Exam.vw_StudentExamResults
AS
SELECT
    er.ResultID, sea.AssignmentID,
    sea.StudentID,  sd.FullName    AS StudentName,    sd.Email AS StudentEmail,
    sea.ExamID,     ed.ExamTitle,  ed.ExamType,
    ed.CourseName,  ed.InstructorName,
    ed.ExamDate,    ed.IntakeName, ed.BranchName, ed.TrackName,
    er.TotalScore,  ed.TotalDegree AS MaxScore,
    CAST(er.TotalScore * 100.0 / NULLIF(ed.TotalDegree,0) AS DECIMAL(5,2)) AS ScorePercentage,
    er.IsPassed, er.IsFinalized,
    sea.IsCompleted, sea.StartedAt, sea.SubmittedAt
FROM Exam.ExamResults er
JOIN Exam.StudentExamAssignments sea ON er.AssignmentID = sea.AssignmentID
JOIN Training.vw_StudentDetails  sd  ON sea.StudentID   = sd.StudentID
JOIN Exam.vw_ExamDetails         ed  ON sea.ExamID      = ed.ExamID;
GO

------------------------------------------------------------
--     Pending text answers awaiting instructor review
------------------------------------------------------------
CREATE OR ALTER VIEW Exam.vw_PendingTextReview
AS
SELECT
    sa.AnswerID,
    sd.StudentID, sd.FullName AS StudentName,
    ed.ExamID,    ed.ExamTitle, ed.CourseName, ed.InstructorName,
    q.QuestionID, q.QuestionText, q.CorrectAnswer AS ModelAnswer,
    sa.AnswerText AS StudentAnswer,
    eq.Degree     AS MaxDegree,
    sa.AwardedDegree,
    sa.IsCorrect,
    sa.ReviewDate
FROM Exam.StudentAnswers           sa
JOIN Exam.Questions                q   ON sa.QuestionID    = q.QuestionID   AND q.QuestionType = 'TXT'
JOIN Exam.StudentExamAssignments   sea ON sa.AssignmentID  = sea.AssignmentID
JOIN Training.vw_StudentDetails    sd  ON sea.StudentID    = sd.StudentID
JOIN Exam.vw_ExamDetails           ed  ON sea.ExamID       = ed.ExamID
JOIN Exam.ExamQuestions            eq  ON eq.ExamID = sea.ExamID AND eq.QuestionID = sa.QuestionID
WHERE sa.IsCorrect IS NULL;
GO

------------------------------------------------------------
--       Exam statistics summary
------------------------------------------------------------
CREATE OR ALTER VIEW Exam.vw_ExamStatistics
AS
SELECT
    ed.ExamID, ed.ExamTitle, ed.CourseName, ed.InstructorName, ed.ExamDate,
    COUNT(sea.AssignmentID)              AS TotalAssigned,
    SUM(CAST(sea.IsCompleted AS INT))    AS TotalCompleted,
    AVG(er.TotalScore)                   AS AverageScore,
    MAX(er.TotalScore)                   AS HighestScore,
    MIN(er.TotalScore)                   AS LowestScore,
    SUM(CASE WHEN er.IsPassed = 1 THEN 1 ELSE 0 END) AS PassedCount,
    ed.TotalDegree
FROM Exam.vw_ExamDetails ed
LEFT JOIN Exam.StudentExamAssignments sea ON sea.ExamID      = ed.ExamID
LEFT JOIN Exam.ExamResults            er  ON er.AssignmentID = sea.AssignmentID
GROUP BY ed.ExamID, ed.ExamTitle, ed.CourseName, ed.InstructorName, ed.ExamDate, ed.TotalDegree;
GO

------------------------------------------------------------
--      Courses with question pool counts       
------------------------------------------------------------
CREATE OR ALTER VIEW Exam.vw_CourseQuestionCounts
AS
SELECT
    c.CourseID, c.CourseName, c.MaxDegree, c.MinDegree,
    COUNT(q.QuestionID)                                    AS TotalQuestions,
    SUM(CASE WHEN q.QuestionType = 'MCQ' THEN 1 ELSE 0 END) AS MCQCount,
    SUM(CASE WHEN q.QuestionType = 'T_F' THEN 1 ELSE 0 END) AS TFCount,
    SUM(CASE WHEN q.QuestionType = 'TXT' THEN 1 ELSE 0 END) AS TXTCount
FROM Training.Courses c
LEFT JOIN Exam.Questions q ON q.CourseID = c.CourseID AND q.IsActive = 1
GROUP BY c.CourseID, c.CourseName, c.MaxDegree, c.MinDegree;
GO
