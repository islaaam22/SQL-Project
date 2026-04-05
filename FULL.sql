

USE master;
GO

-- Drop and recreate if exists
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'ExaminationSystemDB')
BEGIN
    ALTER DATABASE ExaminationSystemDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ExaminationSystemDB;
END
GO


-- SECTION 1: DATABASE WITH FILEGROUPS


CREATE DATABASE ExaminationSystemDB
ON PRIMARY
(
    NAME     = N'ExamDB_Primary',
    FILENAME = N'C:\SQLData\ExamDB_Primary.mdf',
    SIZE     = 100MB, MAXSIZE = 1GB, FILEGROWTH = 20MB
),
FILEGROUP FG_UserData
(
    NAME     = N'ExamDB_UserData',
    FILENAME = N'C:\SQLData\ExamDB_UserData.ndf',
    SIZE     = 50MB, MAXSIZE = 500MB, FILEGROWTH = 10MB
),
FILEGROUP FG_Questions
(
    NAME     = N'ExamDB_Questions',
    FILENAME = N'C:\SQLData\ExamDB_Questions.ndf',
    SIZE     = 100MB, MAXSIZE = 1GB, FILEGROWTH = 20MB
),
FILEGROUP FG_Exams
(
    NAME     = N'ExamDB_Exams',
    FILENAME = N'C:\SQLData\ExamDB_Exams.ndf',
    SIZE     = 100MB, MAXSIZE = 1GB, FILEGROWTH = 20MB
),
FILEGROUP FG_Answers
(
    NAME     = N'ExamDB_Answers',
    FILENAME = N'C:\SQLData\ExamDB_Answers.ndf',
    SIZE     = 200MB, MAXSIZE = 5GB, FILEGROWTH = 50MB
)
LOG ON
(
    NAME     = N'ExamDB_Log',
    FILENAME = N'C:\SQLData\ExamDB_Log.ldf',
    SIZE     = 50MB, MAXSIZE = 2GB, FILEGROWTH = 10MB
);
GO

USE ExaminationSystemDB;
GO


-- SCHEMAS
CREATE SCHEMA Security;
GO  -- Accounts, audit
CREATE SCHEMA Training; 
GO  -- Branches, tracks, intakes, students, instructors, courses, classes
CREATE SCHEMA Exam; 
GO  -- Questions, exams, answers, results


-- 3.1 Training Schema and tables
-- Branches: physical locations of the training center
CREATE TABLE Training.Branches
(
    BranchID    INT           IDENTITY(1,1) NOT NULL,
    BranchName  NVARCHAR(100) NOT NULL,
    Location    NVARCHAR(200) NOT NULL,
    IsActive    BIT           NOT NULL CONSTRAINT DF_Branches_IsActive DEFAULT 1,
    CreatedDate DATETIME2     NOT NULL CONSTRAINT DF_Branches_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Branches PRIMARY KEY CLUSTERED (BranchID),
    CONSTRAINT UQ_Branches_Name UNIQUE (BranchName)
) ON FG_UserData;

-- Tracks: specialization tracks within a branch
CREATE TABLE Training.Tracks
(
    TrackID     INT           IDENTITY(1,1) NOT NULL,
    TrackName   NVARCHAR(100) NOT NULL,
    BranchID    INT           NOT NULL,
    IsActive    BIT           NOT NULL CONSTRAINT DF_Tracks_IsActive DEFAULT 1,
    CreatedDate DATETIME2     NOT NULL CONSTRAINT DF_Tracks_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Tracks PRIMARY KEY CLUSTERED (TrackID),
    CONSTRAINT FK_Tracks_Branch FOREIGN KEY (BranchID) REFERENCES Training.Branches(BranchID),
    CONSTRAINT UQ_Track_Branch UNIQUE (TrackName, BranchID)
) ON FG_UserData;
 
 ALTER TABLE Training.Tracks
 ADD DeptID INT NULL;  
 ADD CONSTRAINT FK_TRACK_Departments
FOREIGN KEY (DeptId) REFERENCES Training.Department (DeptId);

CREATE TABLE Training.Department (
    DeptID INT IDENTITY(1,1) PRIMARY KEY,
    DeptName VARCHAR(100) NOT NULL
) ON FG_UserData;


ALTER TABLE Training.Instructors
ADD CONSTRAINT FK_Instructors_Department
FOREIGN KEY (DeptId) REFERENCES Training.Department(DeptId);

-- Intakes: cohort/batch of students
CREATE TABLE Training.Intakes
(
    IntakeID    INT          IDENTITY(1,1) NOT NULL,
    IntakeName  NVARCHAR(50) NOT NULL,
    StartDate   DATE         NOT NULL,
    EndDate     DATE         NULL,
    IsActive    BIT          NOT NULL CONSTRAINT DF_Intakes_IsActive DEFAULT 1,
    CreatedDate DATETIME2    NOT NULL CONSTRAINT DF_Intakes_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Intakes PRIMARY KEY CLUSTERED (IntakeID),
    CONSTRAINT UQ_Intakes_Name UNIQUE (IntakeName),
    CONSTRAINT CHK_Intakes_Dates CHECK (EndDate IS NULL OR EndDate > StartDate)
) ON FG_UserData;

-- Instructors
CREATE TABLE Training.Instructors
(
    InstructorID INT           IDENTITY(1,1) NOT NULL,
    FirstName    NVARCHAR(50)  NOT NULL,
    LastName     NVARCHAR(50)  NOT NULL,
    Email        NVARCHAR(100) NOT NULL,
    Phone        NVARCHAR(20)  NULL,
    HireDate     DATE          NOT NULL CONSTRAINT DF_Instructors_HireDate DEFAULT GETDATE(),
    IsActive     BIT           NOT NULL CONSTRAINT DF_Instructors_IsActive DEFAULT 1,
    CreatedDate  DATETIME2     NOT NULL CONSTRAINT DF_Instructors_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Instructors PRIMARY KEY CLUSTERED (InstructorID),
    CONSTRAINT UQ_Instructors_Email UNIQUE (Email)
) ON FG_UserData;

-- Courses
CREATE TABLE Training.Courses
(
    CourseID    INT            IDENTITY(1,1) NOT NULL,
    CourseName  NVARCHAR(100)  NOT NULL,
    Description NVARCHAR(MAX)  NULL,
    MaxDegree   DECIMAL(6,2)   NOT NULL,
    MinDegree   DECIMAL(6,2)   NOT NULL,
    IsActive    BIT            NOT NULL CONSTRAINT DF_Courses_IsActive DEFAULT 1,
    CreatedDate DATETIME2      NOT NULL CONSTRAINT DF_Courses_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Courses PRIMARY KEY CLUSTERED (CourseID),
    CONSTRAINT CHK_Courses_Degrees CHECK (MinDegree >= 0 AND MaxDegree > MinDegree)
) ON [PRIMARY];

-- Classes: instructor teaches a course for a specific intake/branch/track/year
--          Instructor can be changed each year (new row each year)
CREATE TABLE Training.Classes
(
    ClassID      INT       IDENTITY(1,1) NOT NULL,
    CourseID     INT       NOT NULL,
    InstructorID INT       NOT NULL,
    IntakeID     INT       NOT NULL,
    BranchID     INT       NOT NULL,
    TrackID      INT       NOT NULL,
    AcademicYear CHAR(9)   NOT NULL,  -- e.g. '2024-2025'
    IsActive     BIT       NOT NULL CONSTRAINT DF_Classes_IsActive DEFAULT 1,
    CreatedDate  DATETIME2 NOT NULL CONSTRAINT DF_Classes_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Classes PRIMARY KEY CLUSTERED (ClassID),
    CONSTRAINT FK_Classes_Course      FOREIGN KEY (CourseID)     REFERENCES Training.Courses(CourseID),
    CONSTRAINT FK_Classes_Instructor  FOREIGN KEY (InstructorID) REFERENCES Training.Instructors(InstructorID),
    CONSTRAINT FK_Classes_Intake      FOREIGN KEY (IntakeID)     REFERENCES Training.Intakes(IntakeID),
    CONSTRAINT FK_Classes_Branch      FOREIGN KEY (BranchID)     REFERENCES Training.Branches(BranchID),
    CONSTRAINT FK_Classes_Track       FOREIGN KEY (TrackID)      REFERENCES Training.Tracks(TrackID),
    CONSTRAINT UQ_Classes UNIQUE (CourseID, IntakeID, BranchID, TrackID, AcademicYear),
    CONSTRAINT CHK_Classes_Year CHECK (AcademicYear LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9]')
) ON FG_UserData;

-- Students
CREATE TABLE Training.Students
(
    StudentID   INT           IDENTITY(1,1) NOT NULL,
    FirstName   NVARCHAR(50)  NOT NULL,
    LastName    NVARCHAR(50)  NOT NULL,
    Email       NVARCHAR(100) NOT NULL,
    Phone       NVARCHAR(20)  NULL,
    DateOfBirth DATE          NULL,
    NationalID  NVARCHAR(20)  NULL,
    IntakeID    INT           NOT NULL,
    BranchID    INT           NOT NULL,
    TrackID     INT           NOT NULL,
    IsActive    BIT           NOT NULL CONSTRAINT DF_Students_IsActive DEFAULT 1,
    CreatedDate DATETIME2     NOT NULL CONSTRAINT DF_Students_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Students PRIMARY KEY CLUSTERED (StudentID),
    CONSTRAINT FK_Students_Intake  FOREIGN KEY (IntakeID) REFERENCES Training.Intakes(IntakeID),
    CONSTRAINT FK_Students_Branch  FOREIGN KEY (BranchID) REFERENCES Training.Branches(BranchID),
    CONSTRAINT FK_Students_Track   FOREIGN KEY (TrackID)  REFERENCES Training.Tracks(TrackID),
    CONSTRAINT UQ_Students_Email      UNIQUE (Email),
    CONSTRAINT UQ_Students_NationalID UNIQUE (NationalID)
) ON FG_UserData;



-- 3.2 Exam Schema
-- Question Pool  
CREATE TABLE Exam.Questions
(
    QuestionID          INT           IDENTITY(1,1) NOT NULL,
    CourseID            INT           NOT NULL,
    QuestionText        NVARCHAR(MAX) NOT NULL,
    QuestionType        CHAR(3)       NOT NULL,  -- 'MCQ' | 'T_F' | 'TXT'
    CorrectAnswer       NVARCHAR(MAX) NULL,       -- T_F: 'True'/'False' | TXT: model answer | MCQ: NULL (use Choices)
    Difficulty          TINYINT       NOT NULL CONSTRAINT DF_Questions_Difficulty DEFAULT 2,  -- 1=Easy 2=Medium 3=Hard
    CreatedByInstructor INT           NOT NULL,
    IsActive            BIT           NOT NULL CONSTRAINT DF_Questions_IsActive DEFAULT 1,
    CreatedDate         DATETIME2     NOT NULL CONSTRAINT DF_Questions_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Questions PRIMARY KEY CLUSTERED (QuestionID),
    CONSTRAINT FK_Questions_Course      FOREIGN KEY (CourseID)            REFERENCES Training.Courses(CourseID),
    CONSTRAINT FK_Questions_Instructor  FOREIGN KEY (CreatedByInstructor) REFERENCES Training.Instructors(InstructorID),
    CONSTRAINT CHK_Questions_Type       CHECK (QuestionType IN ('MCQ','T_F','TXT')),
    CONSTRAINT CHK_Questions_Difficulty CHECK (Difficulty BETWEEN 1 AND 3)
) ON FG_Questions;

-- MCQ Answer Choices
CREATE TABLE Exam.QuestionChoices
(
    ChoiceID    INT           IDENTITY(1,1) NOT NULL,
    QuestionID  INT           NOT NULL,
    ChoiceText  NVARCHAR(500) NOT NULL,
    IsCorrect   BIT           NOT NULL CONSTRAINT DF_Choices_IsCorrect DEFAULT 0,
    ChoiceOrder TINYINT       NOT NULL CONSTRAINT DF_Choices_Order DEFAULT 1,
    CONSTRAINT PK_QuestionChoices PRIMARY KEY CLUSTERED (ChoiceID),
    CONSTRAINT FK_Choices_Question FOREIGN KEY (QuestionID) REFERENCES Exam.Questions(QuestionID) ON DELETE CASCADE
) ON FG_Questions;

-- Exams
CREATE TABLE Exam.Exams
(
    ExamID            INT            IDENTITY(1,1) NOT NULL,
    ExamTitle         NVARCHAR(200)  NOT NULL,
    ExamType          NVARCHAR(20)   NOT NULL,  -- 'Exam' | 'Corrective'
    ClassID           INT            NOT NULL,
    ExamDate          DATE           NOT NULL,
    StartTime         TIME           NOT NULL,
    EndTime           TIME           NOT NULL,
    TotalTimeMinutes  INT            NOT NULL,
    TotalDegree       DECIMAL(6,2)   NOT NULL,
    AllowanceOptions  NVARCHAR(500)  NULL,
    IsPublished       BIT            NOT NULL CONSTRAINT DF_Exams_IsPublished DEFAULT 0,
    IsActive          BIT            NOT NULL CONSTRAINT DF_Exams_IsActive DEFAULT 1,
    CreatedDate       DATETIME2      NOT NULL CONSTRAINT DF_Exams_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_Exams PRIMARY KEY CLUSTERED (ExamID),
    CONSTRAINT FK_Exams_Class  FOREIGN KEY (ClassID) REFERENCES Training.Classes(ClassID),
    CONSTRAINT CHK_Exams_Type  CHECK (ExamType IN ('Exam','Corrective')),
    CONSTRAINT CHK_Exams_Time  CHECK (EndTime > StartTime),
    CONSTRAINT CHK_Exams_Degree CHECK (TotalDegree > 0),
    CONSTRAINT CHK_Exams_TotalTime CHECK (TotalTimeMinutes > 0)
) ON FG_Exams;

-- Exam Questions (questions selected for a specific exam)
CREATE TABLE Exam.ExamQuestions
(
    ExamQuestionID INT          IDENTITY(1,1) NOT NULL,
    ExamID         INT          NOT NULL,
    QuestionID     INT          NOT NULL,
    Degree         DECIMAL(6,2) NOT NULL,
    QuestionOrder  INT          NOT NULL CONSTRAINT DF_EQ_Order DEFAULT 1,
    CONSTRAINT PK_ExamQuestions PRIMARY KEY CLUSTERED (ExamQuestionID),
    CONSTRAINT FK_EQ_Exam     FOREIGN KEY (ExamID)     REFERENCES Exam.Exams(ExamID),
    CONSTRAINT FK_EQ_Question FOREIGN KEY (QuestionID) REFERENCES Exam.Questions(QuestionID),
    CONSTRAINT UQ_ExamQuestion UNIQUE (ExamID, QuestionID),
    CONSTRAINT CHK_EQ_Degree   CHECK (Degree > 0)
) ON FG_Exams;

-- Student-to-Exam Assignments (who is allowed to sit which exam)
CREATE TABLE Exam.StudentExamAssignments
(
    AssignmentID INT       IDENTITY(1,1) NOT NULL,
    ExamID       INT       NOT NULL,
    StudentID    INT       NOT NULL,
    IsCompleted  BIT       NOT NULL CONSTRAINT DF_SEA_IsCompleted DEFAULT 0,
    StartedAt    DATETIME2 NULL,
    SubmittedAt  DATETIME2 NULL,
    CONSTRAINT PK_StudentExamAssignments PRIMARY KEY CLUSTERED (AssignmentID),
    CONSTRAINT FK_SEA_Exam    FOREIGN KEY (ExamID)    REFERENCES Exam.Exams(ExamID),
    CONSTRAINT FK_SEA_Student FOREIGN KEY (StudentID) REFERENCES Training.Students(StudentID),
    CONSTRAINT UQ_SEA_ExamStudent UNIQUE (ExamID, StudentID)
) ON FG_Exams;

-- Student Answers
CREATE TABLE Exam.StudentAnswers
(
    AnswerID      INT            IDENTITY(1,1) NOT NULL,
    AssignmentID  INT            NOT NULL,
    QuestionID    INT            NOT NULL,
    ChoiceID      INT            NULL,           -- MCQ: selected choice
    AnswerText    NVARCHAR(MAX)  NULL,           -- T_F / TXT: student text
    IsCorrect     BIT            NULL,           -- NULL for TXT (pending review)
    AwardedDegree DECIMAL(6,2)   NULL,
    ReviewedBy    INT            NULL,           -- Instructor who reviewed TXT
    ReviewDate    DATETIME2      NULL,
    CONSTRAINT PK_StudentAnswers PRIMARY KEY CLUSTERED (AnswerID),
    CONSTRAINT FK_SA_Assignment FOREIGN KEY (AssignmentID) REFERENCES Exam.StudentExamAssignments(AssignmentID),
    CONSTRAINT FK_SA_Question   FOREIGN KEY (QuestionID)   REFERENCES Exam.Questions(QuestionID),
    CONSTRAINT FK_SA_Choice     FOREIGN KEY (ChoiceID)     REFERENCES Exam.QuestionChoices(ChoiceID),
    CONSTRAINT FK_SA_Reviewer   FOREIGN KEY (ReviewedBy)   REFERENCES Training.Instructors(InstructorID),
    CONSTRAINT UQ_SA_AssignmentQuestion UNIQUE (AssignmentID, QuestionID)
) ON FG_Answers;

-- Exam Results (one record per student per exam)
CREATE TABLE Exam.ExamResults
(
    ResultID      INT          IDENTITY(1,1) NOT NULL,
    AssignmentID  INT          NOT NULL,
    TotalScore    DECIMAL(6,2) NOT NULL CONSTRAINT DF_Results_TotalScore DEFAULT 0,
    IsPassed      BIT          NULL,           -- NULL until finalized
    IsFinalized   BIT          NOT NULL CONSTRAINT DF_Results_IsFinalized DEFAULT 0,
    FinalizedBy   INT          NULL,
    FinalizedDate DATETIME2    NULL,
    Notes         NVARCHAR(500) NULL,
    CreatedDate   DATETIME2    NOT NULL CONSTRAINT DF_Results_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_ExamResults PRIMARY KEY CLUSTERED (ResultID),
    CONSTRAINT FK_Results_Assignment  FOREIGN KEY (AssignmentID) REFERENCES Exam.StudentExamAssignments(AssignmentID),
    CONSTRAINT FK_Results_Finalizer   FOREIGN KEY (FinalizedBy)  REFERENCES Training.Instructors(InstructorID),
    CONSTRAINT UQ_Results_Assignment  UNIQUE (AssignmentID)
) ON FG_Answers;


-- 3.3 Security Schema 
-- System Accounts
CREATE TABLE Security.SystemUsers
(
    UserID       INT           IDENTITY(1,1) NOT NULL,
    Username     NVARCHAR(50)  NOT NULL,
    PasswordHash VARBINARY(32) NOT NULL,   
    UserType     NVARCHAR(20)  NOT NULL,   -- 'Admin'|'TrainingManager'|'Instructor'|'Student'
    ReferenceID  INT           NULL,       -- InstructorID or StudentID
    IsActive     BIT           NOT NULL CONSTRAINT DF_SysUsers_IsActive DEFAULT 1,
    LastLogin    DATETIME2     NULL,
    CreatedDate  DATETIME2     NOT NULL CONSTRAINT DF_SysUsers_CreatedDate DEFAULT GETDATE(),
    CONSTRAINT PK_SystemUsers PRIMARY KEY CLUSTERED (UserID),
    CONSTRAINT UQ_SystemUsers_Username UNIQUE (Username),
    CONSTRAINT CHK_SysUsers_Type CHECK (UserType IN ('Admin','TrainingManager','Instructor','Student'))
) ON [PRIMARY];

-- Audit Log
CREATE TABLE Security.AuditLog
(
    LogID     BIGINT        IDENTITY(1,1) NOT NULL,
    UserID    INT           NULL,
    Action    NVARCHAR(100) NOT NULL,
    TableName NVARCHAR(100) NULL,
    RecordID  INT           NULL,
    OldValues NVARCHAR(MAX) NULL,
    NewValues NVARCHAR(MAX) NULL,
    LogDate   DATETIME2     NOT NULL CONSTRAINT DF_AuditLog_LogDate DEFAULT GETDATE(),
    CONSTRAINT PK_AuditLog PRIMARY KEY CLUSTERED (LogID)
) ON [PRIMARY];
GO






--  STORED PROCEDURES
-- ============================================================

/* ─── TRAINING MANAGER ─────────────────────────────────── */

CREATE OR ALTER PROCEDURE Training.usp_AddBranch
    @BranchName NVARCHAR(100),
    @Location   NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Training.Branches WHERE BranchName = @BranchName)
    BEGIN RAISERROR('Branch "%s" already exists.',16,1,@BranchName); RETURN; END
    INSERT INTO Training.Branches (BranchName, Location) VALUES (@BranchName, @Location);
    SELECT SCOPE_IDENTITY() AS NewBranchID;
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_EditBranch
    @BranchID   INT,
    @BranchName NVARCHAR(100) = NULL,
    @Location   NVARCHAR(200) = NULL,
    @IsActive   BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Training.Branches
    SET BranchName = ISNULL(@BranchName, BranchName),
        Location   = ISNULL(@Location,   Location),
        IsActive   = ISNULL(@IsActive,   IsActive)
    WHERE BranchID = @BranchID;
    IF @@ROWCOUNT = 0 RAISERROR('Branch %d not found.',16,1,@BranchID);
    ELSE SELECT 'Branch updated.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_AddTrack
    @TrackName NVARCHAR(100),
    @BranchID  INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Training.Branches WHERE BranchID = @BranchID AND IsActive = 1)
    BEGIN RAISERROR('Branch %d not found or inactive.',16,1,@BranchID); RETURN; END
    INSERT INTO Training.Tracks (TrackName, BranchID) VALUES (@TrackName, @BranchID);
    SELECT SCOPE_IDENTITY() AS NewTrackID;
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_EditTrack
    @TrackID   INT,
    @TrackName NVARCHAR(100) = NULL,
    @BranchID  INT           = NULL,
    @IsActive  BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Training.Tracks
    SET TrackName = ISNULL(@TrackName, TrackName),
        BranchID  = ISNULL(@BranchID,  BranchID),
        IsActive  = ISNULL(@IsActive,  IsActive)
    WHERE TrackID = @TrackID;
    IF @@ROWCOUNT = 0 RAISERROR('Track %d not found.',16,1,@TrackID);
    ELSE SELECT 'Track updated.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_AddIntake
    @IntakeName NVARCHAR(50),
    @StartDate  DATE,
    @EndDate    DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Training.Intakes (IntakeName, StartDate, EndDate) VALUES (@IntakeName, @StartDate, @EndDate);
    SELECT SCOPE_IDENTITY() AS NewIntakeID;
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_AddInstructor
    @FirstName NVARCHAR(50),
    @LastName  NVARCHAR(50),
    @Email     NVARCHAR(100),
    @Phone     NVARCHAR(20) = NULL,
    @Username  NVARCHAR(50) = NULL,
    @Password  NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        IF EXISTS (SELECT 1 FROM Training.Instructors WHERE Email = @Email)
        BEGIN RAISERROR('Instructor email "%s" already exists.',16,1,@Email); ROLLBACK; RETURN; END

        INSERT INTO Training.Instructors (FirstName, LastName, Email, Phone)
        VALUES (@FirstName, @LastName, @Email, @Phone);
        DECLARE @IID INT = SCOPE_IDENTITY();

        DECLARE @U NVARCHAR(50) = ISNULL(@Username, 'I' + CAST(@IID AS NVARCHAR));
        DECLARE @P NVARCHAR(50) = ISNULL(@Password, 'Instr@' + CAST(@IID AS NVARCHAR));
        INSERT INTO Security.SystemUsers (Username, PasswordHash, UserType, ReferenceID)
        VALUES (@U, HASHBYTES('SHA2_256', @P), 'Instructor', @IID);

        COMMIT;
        SELECT @IID AS NewInstructorID, @U AS Username, @P AS DefaultPassword;
    END TRY
    BEGIN CATCH ROLLBACK; THROW; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_AddStudent
    @FirstName   NVARCHAR(50),
    @LastName    NVARCHAR(50),
    @Email       NVARCHAR(100),
    @Phone       NVARCHAR(20)  = NULL,
    @DateOfBirth DATE          = NULL,
    @NationalID  NVARCHAR(20)  = NULL,
    @IntakeID    INT,
    @BranchID    INT,
    @TrackID     INT,
    @Username    NVARCHAR(50)  = NULL,
    @Password    NVARCHAR(50)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        IF EXISTS (SELECT 1 FROM Training.Students WHERE Email = @Email)
        BEGIN RAISERROR('Student email "%s" already exists.',16,1,@Email); ROLLBACK; RETURN; END

        INSERT INTO Training.Students (FirstName,LastName,Email,Phone,DateOfBirth,NationalID,IntakeID,BranchID,TrackID)
        VALUES (@FirstName,@LastName,@Email,@Phone,@DateOfBirth,@NationalID,@IntakeID,@BranchID,@TrackID);
        DECLARE @SID INT = SCOPE_IDENTITY();

        DECLARE @U NVARCHAR(50) = ISNULL(@Username, 'S' + CAST(@SID AS NVARCHAR));
        DECLARE @P NVARCHAR(50) = ISNULL(@Password, 'Std@' + CAST(@SID AS NVARCHAR));
        INSERT INTO Security.SystemUsers (Username, PasswordHash, UserType, ReferenceID)
        VALUES (@U, HASHBYTES('SHA2_256', @P), 'Student', @SID);

        COMMIT;
        SELECT @SID AS NewStudentID, @U AS Username, @P AS DefaultPassword;
    END TRY
    BEGIN CATCH ROLLBACK; THROW; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_EditStudent
    @StudentID   INT,
    @FirstName   NVARCHAR(50)  = NULL,
    @LastName    NVARCHAR(50)  = NULL,
    @Email       NVARCHAR(100) = NULL,
    @Phone       NVARCHAR(20)  = NULL,
    @IntakeID    INT           = NULL,
    @BranchID    INT           = NULL,
    @TrackID     INT           = NULL,
    @IsActive    BIT           = NULL
AS
BEGIN
    
    UPDATE Training.Students
    SET FirstName = ISNULL(@FirstName, FirstName),
        LastName  = ISNULL(@LastName,  LastName),
        Email     = ISNULL(@Email,     Email),
        Phone     = ISNULL(@Phone,     Phone),
        IntakeID  = ISNULL(@IntakeID,  IntakeID),
        BranchID  = ISNULL(@BranchID,  BranchID),
        TrackID   = ISNULL(@TrackID,   TrackID),
        IsActive  = ISNULL(@IsActive,  IsActive)
    WHERE StudentID = @StudentID;
    IF @@ROWCOUNT = 0 RAISERROR('Student %d not found.',16,1,@StudentID);
    ELSE SELECT 'Student updated.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Training.usp_AssignInstructorToClass
    @CourseID     INT,
    @InstructorID INT,
    @IntakeID     INT,
    @BranchID     INT,
    @TrackID      INT,
    @AcademicYear CHAR(9)
AS
BEGIN
    SET NOCOUNT ON;

    MERGE Training.Classes AS T
    USING (
        SELECT 
            @CourseID     AS CourseID,
            @IntakeID     AS IntakeID,
            @BranchID     AS BranchID,
            @TrackID      AS TrackID,
            @AcademicYear AS AcademicYear
    ) AS S
    ON T.CourseID = S.CourseID 
       AND T.IntakeID = S.IntakeID 
       AND T.BranchID = S.BranchID
       AND T.TrackID = S.TrackID 
       AND T.AcademicYear = S.AcademicYear

    WHEN MATCHED THEN
        UPDATE SET 
            InstructorID = @InstructorID, 
            IsActive = 1

    WHEN NOT MATCHED THEN
        INSERT (CourseID, InstructorID, IntakeID, BranchID, TrackID, AcademicYear)
        VALUES (S.CourseID, @InstructorID, S.IntakeID, S.BranchID, S.TrackID, S.AcademicYear);

    SELECT SCOPE_IDENTITY() AS ClassID;
END;
GO

/* ─── INSTRUCTOR ───────────────────────────────────────── */

CREATE OR ALTER PROCEDURE Exam.usp_AddQuestion
    @CourseID      INT,
    @InstructorID  INT,
    @QuestionText  NVARCHAR(MAX),
    @QuestionType  CHAR(3),
    @CorrectAnswer NVARCHAR(MAX) = NULL,
    @Difficulty    TINYINT       = 2
AS
BEGIN
    SET NOCOUNT ON;
    
    IF NOT EXISTS (SELECT 1 FROM Training.Classes WHERE CourseID=@CourseID AND InstructorID=@InstructorID AND IsActive=1)
    BEGIN RAISERROR('Instructor does not teach this course.',16,1); RETURN; END

    IF @QuestionType NOT IN ('MCQ','T_F','TXT')
    BEGIN RAISERROR('Invalid question type. Use MCQ, T_F, or TXT.',16,1); RETURN; END

    IF @QuestionType = 'T_F' AND @CorrectAnswer NOT IN ('True','False')
    BEGIN RAISERROR('T/F correct answer must be "True" or "False".',16,1); RETURN; END

    INSERT INTO Exam.Questions (CourseID,QuestionText,QuestionType,CorrectAnswer,Difficulty,CreatedByInstructor)
    VALUES (@CourseID,@QuestionText,@QuestionType,@CorrectAnswer,@Difficulty,@InstructorID);

    SELECT SCOPE_IDENTITY() AS NewQuestionID;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_AddMCQChoices
    @QuestionID  INT,
    @Choice1Text NVARCHAR(500), @Choice1Correct BIT,
    @Choice2Text NVARCHAR(500), @Choice2Correct BIT,
    @Choice3Text NVARCHAR(500) = NULL, @Choice3Correct BIT = 0,
    @Choice4Text NVARCHAR(500) = NULL, @Choice4Correct BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    
    IF NOT EXISTS (SELECT 1 FROM Exam.Questions WHERE QuestionID=@QuestionID AND QuestionType='MCQ')
    BEGIN RAISERROR('Question %d is not an MCQ.',16,1,@QuestionID); RETURN; END


    DECLARE @CorrectCount INT =
        CAST(@Choice1Correct AS INT)     +         CAST(@Choice2Correct AS INT)    +
        ISNULL(CAST(@Choice3Correct AS INT),0) + ISNULL(CAST(@Choice4Correct AS INT),0);

    IF @CorrectCount <> 1
    BEGIN RAISERROR('MCQ must have exactly 1 correct answer (got %d).',16,1,@CorrectCount); RETURN; END

    -- Replace existing choices
    DELETE FROM Exam.QuestionChoices WHERE QuestionID=@QuestionID;

    INSERT INTO Exam.QuestionChoices (QuestionID,ChoiceText,IsCorrect,ChoiceOrder)
    VALUES (@QuestionID,@Choice1Text,@Choice1Correct,1),
           (@QuestionID,@Choice2Text,@Choice2Correct,2);

    IF @Choice3Text IS NOT NULL
        INSERT INTO Exam.QuestionChoices (QuestionID,ChoiceText,IsCorrect,ChoiceOrder)
        VALUES (@QuestionID,@Choice3Text,@Choice3Correct,3);
    IF @Choice4Text IS NOT NULL
        INSERT INTO Exam.QuestionChoices (QuestionID,ChoiceText,IsCorrect,ChoiceOrder)
        VALUES (@QuestionID,@Choice4Text,@Choice4Correct,4);

    SELECT 'Choices saved.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_CreateExam
    @ExamTitle        NVARCHAR(200),
    @ExamType         NVARCHAR(20),
    @ClassID          INT,
    @InstructorID     INT,
    @ExamDate         DATE,
    @StartTime        TIME,
    @EndTime          TIME,
    @TotalTimeMinutes INT,
    @TotalDegree      DECIMAL(6,2),
    @AllowanceOptions NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Training.Classes WHERE ClassID=@ClassID AND InstructorID=@InstructorID)
    BEGIN RAISERROR('Instructor OR  class NOT VALIDE ',16,1); RETURN; END

    DECLARE @MaxDeg DECIMAL(6,2);
    SELECT @MaxDeg = c.MaxDegree
    FROM Training.Classes cl JOIN Training.Courses c ON cl.CourseID=c.CourseID
    WHERE cl.ClassID = @ClassID;

    IF @TotalDegree > @MaxDeg
    BEGIN RAISERROR('Exam degree  exceeds course max degree ',16,1); RETURN; END

    INSERT INTO Exam.Exams (ExamTitle,ExamType,ClassID,ExamDate,StartTime,EndTime,TotalTimeMinutes,TotalDegree,AllowanceOptions)
    VALUES (@ExamTitle,@ExamType,@ClassID,@ExamDate,@StartTime,@EndTime,@TotalTimeMinutes,@TotalDegree,@AllowanceOptions);

    SELECT SCOPE_IDENTITY() AS NewExamID;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_AddRandomQuestionsToExam
    @ExamID       INT,
    @InstructorID INT,
    @MCQCount     INT          = 0,
    @TFCount      INT          = 0,
    @TXTCount     INT          = 0,
    @MCQDegree    DECIMAL(6,2) = 1,
    @TFDegree     DECIMAL(6,2) = 1,
    @TXTDegree    DECIMAL(6,2) = 2
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        
        IF NOT EXISTS (
            SELECT 1 FROM Exam.Exams e
            JOIN Training.Classes cl ON e.ClassID=cl.ClassID
            WHERE e.ExamID=@ExamID AND cl.InstructorID=@InstructorID
        ) BEGIN RAISERROR('Access denied.',16,1); ROLLBACK; RETURN; END

        DECLARE @CourseID INT;
        SELECT @CourseID = cl.CourseID
        FROM Exam.Exams e JOIN Training.Classes cl ON e.ClassID=cl.ClassID
        WHERE e.ExamID=@ExamID;

        
        IF @MCQCount > 0
            INSERT INTO Exam.ExamQuestions (ExamID, QuestionID, Degree, QuestionOrder)
            SELECT TOP (@MCQCount) @ExamID, QuestionID, @MCQDegree,ROW_NUMBER() OVER (ORDER BY NEWID())
            FROM Exam.Questions
            WHERE CourseID=@CourseID AND QuestionType='MCQ' AND IsActive=1
              AND QuestionID NOT IN (SELECT QuestionID FROM Exam.ExamQuestions WHERE ExamID=@ExamID)
            ORDER BY NEWID();

       
        IF @TFCount > 0
            INSERT INTO Exam.ExamQuestions (ExamID, QuestionID, Degree, QuestionOrder)
            SELECT TOP (@TFCount) @ExamID, QuestionID, @TFDegree, @MCQCount + ROW_NUMBER() OVER (ORDER BY NEWID())
            FROM Exam.Questions
            WHERE CourseID=@CourseID AND QuestionType='T_F' AND IsActive=1
              AND QuestionID NOT IN (SELECT QuestionID FROM Exam.ExamQuestions WHERE ExamID=@ExamID)
            ORDER BY NEWID();

       
        IF @TXTCount > 0
            INSERT INTO Exam.ExamQuestions (ExamID, QuestionID, Degree, QuestionOrder)
            SELECT TOP (@TXTCount) @ExamID, QuestionID, @TXTDegree, @MCQCount + @TFCount + ROW_NUMBER() OVER (ORDER BY NEWID())
            FROM Exam.Questions
            WHERE CourseID=@CourseID AND QuestionType='TXT' AND IsActive=1
              AND QuestionID NOT IN (SELECT QuestionID FROM Exam.ExamQuestions WHERE ExamID=@ExamID)
            ORDER BY NEWID();

        COMMIT;
        SELECT eq.ExamQuestionID, q.QuestionType, q.QuestionText, eq.Degree, eq.QuestionOrder
        FROM Exam.ExamQuestions eq
        JOIN Exam.Questions q ON eq.QuestionID=q.QuestionID
        WHERE eq.ExamID=@ExamID ORDER BY eq.QuestionOrder;
    END TRY
    BEGIN CATCH ROLLBACK; THROW; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_AddManualQuestionToExam
    @ExamID       INT,
    @InstructorID INT,
    @QuestionID   INT,
    @Degree       DECIMAL(6,2)
AS
BEGIN
    SET NOCOUNT ON;
   
    IF NOT EXISTS (
        SELECT 1 FROM Exam.Exams e JOIN Training.Classes cl ON e.ClassID=cl.ClassID
        WHERE e.ExamID=@ExamID AND cl.InstructorID=@InstructorID
    ) BEGIN RAISERROR('Access denied.',16,1); RETURN; END

   
    DECLARE @CourseID INT;
    SELECT @CourseID = cl.CourseID FROM Exam.Exams e JOIN Training.Classes cl ON e.ClassID=cl.ClassID WHERE e.ExamID=@ExamID;

    IF NOT EXISTS (SELECT 1 FROM Exam.Questions WHERE QuestionID=@QuestionID AND CourseID=@CourseID)
    BEGIN RAISERROR('Question does not belong to this course.',16,1); RETURN; END

    DECLARE @NextOrder INT = ISNULL((SELECT MAX(QuestionOrder) FROM Exam.ExamQuestions WHERE ExamID=@ExamID),0) + 1;
    INSERT INTO Exam.ExamQuestions (ExamID,QuestionID,Degree,QuestionOrder) VALUES (@ExamID,@QuestionID,@Degree,@NextOrder);
    SELECT 'Question added.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_AssignStudentsToExam
    @ExamID       INT,
    @InstructorID INT,
    @StudentIDs   NVARCHAR(MAX)  
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (
        SELECT 1 FROM Exam.Exams e JOIN Training.Classes cl ON e.ClassID=cl.ClassID
        WHERE e.ExamID=@ExamID AND cl.InstructorID=@InstructorID
    ) BEGIN RAISERROR('Access denied.',16,1); RETURN; END

    INSERT INTO Exam.StudentExamAssignments (ExamID, StudentID)
    SELECT @ExamID, CAST(LTRIM(RTRIM(value)) AS INT)
    FROM STRING_SPLIT(@StudentIDs, ',')
    WHERE CAST(LTRIM(RTRIM(value)) AS INT) NOT IN
          (SELECT StudentID FROM Exam.StudentExamAssignments WHERE ExamID=@ExamID);

    SELECT @@ROWCOUNT AS StudentsAssigned;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_PublishExam
    @ExamID       INT,
    @InstructorID INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (
        SELECT 1 FROM Exam.Exams e JOIN Training.Classes cl ON e.ClassID=cl.ClassID
        WHERE e.ExamID=@ExamID AND cl.InstructorID=@InstructorID
    ) BEGIN RAISERROR('Access denied.',16,1); RETURN; END

    IF NOT EXISTS (SELECT 1 FROM Exam.ExamQuestions WHERE ExamID=@ExamID)
    BEGIN RAISERROR('Cannot publish: no questions added.',16,1); RETURN; END

    IF NOT EXISTS (SELECT 1 FROM Exam.StudentExamAssignments WHERE ExamID=@ExamID)
    BEGIN RAISERROR('Cannot publish: no students assigned.',16,1); RETURN; END

    UPDATE Exam.Exams SET IsPublished=1 WHERE ExamID=@ExamID;
    SELECT 'Exam published.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_ReviewTextAnswer
    @AnswerID      INT,
    @InstructorID  INT,
    @IsCorrect     BIT,
    @AwardedDegree DECIMAL(6,2)
AS
BEGIN
    SET NOCOUNT ON;
    -- Verify instructor has access to this exam
    IF NOT EXISTS (
        SELECT 1 FROM Exam.StudentAnswers sa
        JOIN Exam.StudentExamAssignments sea ON sa.AssignmentID=sea.AssignmentID
        JOIN Exam.Exams e ON sea.ExamID=e.ExamID
        JOIN Training.Classes cl ON e.ClassID=cl.ClassID
        WHERE sa.AnswerID=@AnswerID AND cl.InstructorID=@InstructorID
    ) BEGIN RAISERROR('Access denied.',16,1); RETURN; END

    UPDATE Exam.StudentAnswers
    SET IsCorrect=@IsCorrect, AwardedDegree=@AwardedDegree,
        ReviewedBy=@InstructorID, ReviewDate=GETDATE()
    WHERE AnswerID=@AnswerID;

    -- Recalculate result
    DECLARE @AssignID INT;
    SELECT @AssignID = AssignmentID FROM Exam.StudentAnswers WHERE AnswerID=@AnswerID;
    EXEC Exam.usp_FinalizeExamResult @AssignID, @InstructorID;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_FinalizeExamResult
    @AssignmentID INT,
    @InstructorID INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Score      DECIMAL(6,2) = Exam.fn_CalculateStudentScore(@AssignmentID);
    DECLARE @ExamID     INT;
    DECLARE @MinDeg     DECIMAL(6,2);
    DECLARE @HasPending BIT = 0;

    SELECT @ExamID = ExamID FROM Exam.StudentExamAssignments WHERE AssignmentID=@AssignmentID;
    SELECT @MinDeg = E.TotalDegree/2
    FROM Exam.Exams e  WHERE e.ExamID=@ExamID;

    IF EXISTS (
        SELECT 1 FROM Exam.StudentAnswers sa JOIN Exam.Questions q ON sa.QuestionID=q.QuestionID
        WHERE sa.AssignmentID=@AssignmentID AND q.QuestionType='TXT' AND sa.IsCorrect IS NULL
    ) SET @HasPending = 1;

    MERGE Exam.ExamResults AS T
    USING (SELECT @AssignmentID AS AID) AS S ON T.AssignmentID=S.AID
    WHEN MATCHED THEN UPDATE SET
        TotalScore    = @Score,
        IsPassed      = CASE WHEN @HasPending=0 AND @Score>=@MinDeg THEN 1 WHEN @HasPending=0 THEN 0 ELSE NULL END,
        IsFinalized   = CASE WHEN @HasPending=0 THEN 1 ELSE 0 END,
        FinalizedBy   = CASE WHEN @HasPending=0 THEN @InstructorID ELSE NULL END,
        FinalizedDate = CASE WHEN @HasPending=0 THEN GETDATE() ELSE NULL END
    WHEN NOT MATCHED THEN INSERT (AssignmentID,TotalScore,IsPassed,IsFinalized,FinalizedBy,FinalizedDate)
    VALUES (@AssignmentID,@Score,
            CASE WHEN @HasPending=0 AND @Score>=@MinDeg THEN 1 WHEN @HasPending=0 THEN 0 ELSE NULL END,
            CASE WHEN @HasPending=0 THEN 1 ELSE 0 END,
            CASE WHEN @HasPending=0 THEN @InstructorID ELSE NULL END,
            CASE WHEN @HasPending=0 THEN GETDATE() ELSE NULL END);

    SELECT @Score AS TotalScore, @HasPending AS StillPendingTextReview;
END;
GO

/* ─── STUDENT ──────────────────────────────────────────── */

CREATE OR ALTER PROCEDURE Exam.usp_StudentStartExam
    @StudentID INT,
    @ExamID    INT
AS
BEGIN
    SET NOCOUNT ON;
    IF Exam.fn_CanStudentAccessExam(@StudentID, @ExamID) = 0
    BEGIN RAISERROR('Exam is not available at this time or you are not assigned.',16,1); RETURN; END

    UPDATE Exam.StudentExamAssignments
    SET StartedAt = GETDATE()
    WHERE ExamID=@ExamID AND StudentID=@StudentID AND StartedAt IS NULL;

    -- Return questions WITHOUT correct answers
    SELECT eq.QuestionOrder, q.QuestionID, q.QuestionText, q.QuestionType, eq.Degree,
           qc.ChoiceID, qc.ChoiceText, qc.ChoiceOrder
    FROM Exam.ExamQuestions eq
    JOIN Exam.Questions q ON eq.QuestionID=q.QuestionID
    LEFT JOIN Exam.QuestionChoices qc ON q.QuestionID=qc.QuestionID
    WHERE eq.ExamID=@ExamID
    ORDER BY eq.QuestionOrder, qc.ChoiceOrder;
END;
GO



CREATE OR ALTER PROCEDURE Exam.usp_StudentSubmitAnswer
    @StudentID  INT,
    @ExamID     INT,
    @QuestionID INT,
    @ChoiceID   INT           = NULL,
    @AnswerText NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF Exam.fn_CanStudentAccessExam(@StudentID, @ExamID) = 0
    BEGIN RAISERROR('Exam time expired or not accessible.',16,1); RETURN; END

    DECLARE @AID INT;
    SELECT @AID = AssignmentID FROM Exam.StudentExamAssignments
    WHERE StudentID=@StudentID AND ExamID=@ExamID AND IsCompleted=0;
    

    MERGE Exam.StudentAnswers AS T
    USING (SELECT @AID AS AssignmentID, @QuestionID AS QuestionID) AS S
    ON T.AssignmentID=S.AssignmentID AND T.QuestionID=S.QuestionID
    WHEN MATCHED THEN UPDATE SET ChoiceID=@ChoiceID, AnswerText=@AnswerText
    WHEN NOT MATCHED THEN INSERT (AssignmentID,QuestionID,ChoiceID,AnswerText)
    VALUES (@AID,@QuestionID,@ChoiceID,@AnswerText);

    SELECT 'Answer saved.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_StudentSubmitExam
    @StudentID INT,
    @ExamID    INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        DECLARE @AID INT;
        SELECT @AID = AssignmentID FROM Exam.StudentExamAssignments
        WHERE StudentID=@StudentID AND ExamID=@ExamID AND IsCompleted=0;
        IF @AID IS NULL BEGIN RAISERROR('No active assignment.',16,1); ROLLBACK; RETURN; END

        UPDATE Exam.StudentExamAssignments
        SET IsCompleted=1, SubmittedAt=GETDATE() WHERE AssignmentID=@AID;

        
        DECLARE @Score  DECIMAL(6,2) = Exam.fn_CalculateStudentScore(@AID);
        DECLARE @MinDeg DECIMAL(6,2);
        SELECT @MinDeg = E.TotalDegree/2
        FROM Exam.Exams e WHERE e.ExamID=@ExamID;

        DECLARE @HasPending BIT = 0;
        IF EXISTS (SELECT 1 FROM Exam.StudentAnswers sa JOIN Exam.Questions q ON sa.QuestionID=q.QuestionID
                   WHERE sa.AssignmentID=@AID AND q.QuestionType='TXT' AND sa.IsCorrect IS NULL)
            SET @HasPending = 1;

        INSERT INTO Exam.ExamResults (AssignmentID, TotalScore, IsPassed, IsFinalized)
        VALUES (@AID, @Score,
                CASE WHEN @HasPending=0 AND @Score>=@MinDeg THEN 1 WHEN @HasPending=0 THEN 0 ELSE NULL END,
                CASE WHEN @HasPending=0 THEN 1 ELSE 0 END);

        COMMIT;
        SELECT @Score AS AutoGradedScore, @HasPending AS PendingTextReview,
               'Exam submitted successfully.' AS Message;
    END TRY
    BEGIN CATCH ROLLBACK; THROW; END CATCH
END;
GO

/* ─── SEARCH & REPORTS ─────────────────────────────────── */

CREATE OR ALTER PROCEDURE Training.usp_SearchStudents
    @Name     NVARCHAR(100) = NULL,
    @IntakeID INT           = NULL,
    @BranchID INT           = NULL,
    @TrackID  INT           = NULL,
    @IsActive BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM Training.vw_StudentDetails
    WHERE (@Name     IS NULL OR FullName    LIKE '%' + @Name + '%')
      AND (@IntakeID IS NULL OR IntakeID    = @IntakeID)
      AND (@BranchID IS NULL OR BranchID    = @BranchID)
      AND (@TrackID  IS NULL OR TrackID     = @TrackID)
      AND (@IsActive IS NULL OR IsActive    = @IsActive)
    ORDER BY LastName, FirstName;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_SearchQuestions
    @CourseID     INT    = NULL,
    @QuestionType CHAR(3)= NULL,
    @Difficulty   TINYINT= NULL,
    @SearchText   NVARCHAR(200) = NULL,
    @IsActive     BIT    = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM Exam.vw_QuestionPool
    WHERE (@CourseID     IS NULL OR CourseID      = @CourseID)
      AND (@QuestionType IS NULL OR QuestionType  = @QuestionType)
      AND (@Difficulty   IS NULL OR Difficulty    = @Difficulty)
      AND (@SearchText   IS NULL OR QuestionText  LIKE '%' + @SearchText + '%')
      AND (@IsActive     IS NULL OR IsActive      = @IsActive)
    ORDER BY CourseName, QuestionType, Difficulty;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_GetStudentResults
    @StudentID INT,
    @CourseID  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM Exam.vw_StudentExamResults
    WHERE StudentID = @StudentID
    --  AND (@CourseID IS NULL OR  CourseID = @CourseID)
    ORDER BY ExamDate DESC;
END;
GO

CREATE OR ALTER PROCEDURE Exam.usp_GetExamReport
    @ExamID       INT,
    @InstructorID INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (
        SELECT 1 FROM Exam.Exams e JOIN Training.Classes cl ON e.ClassID=cl.ClassID
        WHERE e.ExamID=@ExamID AND cl.InstructorID=@InstructorID
    ) BEGIN RAISERROR('Access denied.',16,1); RETURN; END

    -- Statistics

    SELECT * FROM Exam.vw_ExamStatistics WHERE ExamID=@ExamID;
    
    -- Individual results
    SELECT * FROM Exam.vw_StudentExamResults WHERE ExamID=@ExamID ORDER BY TotalScore DESC;
    -- Pending text reviews
   
    SELECT * FROM Exam.vw_PendingTextReview WHERE ExamID=@ExamID;
END;
GO





CREATE OR ALTER PROCEDURE Exam.usp_StudentSHOWExam
    @StudentID INT,
    @ExamID    INT
AS
BEGIN
    SET NOCOUNT ON;
    IF Exam.fn_CanStudentAccessExam(@StudentID, @ExamID) = 0
    BEGIN RAISERROR('Exam is not available at this time or you are not assigned.',16,1); RETURN; END


    -- Return questions WITHOUT correct answers
    SELECT eq.QuestionOrder, q.QuestionID, q.QuestionText, q.QuestionType, eq.Degree,
           qc.ChoiceID, qc.ChoiceText, qc.ChoiceOrder
    FROM Exam.ExamQuestions eq
    JOIN Exam.Questions q ON eq.QuestionID=q.QuestionID
    LEFT JOIN Exam.QuestionChoices qc ON q.QuestionID=qc.QuestionID
    WHERE eq.ExamID=@ExamID
    ORDER BY eq.QuestionOrder, qc.ChoiceOrder;
END;
GO


CREATE OR ALTER PROCEDURE Exam.usp_instructorSHOWExam
    @InstructorID INT,
    @ExamID    INT
AS
BEGIN


   
    SELECT eq.QuestionOrder, q.QuestionID, q.QuestionText, q.QuestionType, eq.Degree,
           qc.ChoiceID, qc.ChoiceText,qc.IsCorrect, qc.ChoiceOrder,q.CorrectAnswer
    FROM Exam.ExamQuestions eq
    JOIN Exam.Questions q ON eq.QuestionID=q.QuestionID
    LEFT JOIN Exam.QuestionChoices qc ON q.QuestionID=qc.QuestionID
    WHERE eq.ExamID=@ExamID
    ORDER BY eq.QuestionOrder, qc.ChoiceOrder;
END;
GO

/* ─── SECURITY ─────────────────────────────────────────── */

CREATE OR ALTER PROCEDURE Security.usp_Login
    @Username NVARCHAR(50),
    @Password NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UserID INT; DECLARE @Type NVARCHAR(20); DECLARE @RefID INT; DECLARE @Active BIT;

    SELECT @UserID=UserID, @Type=UserType, @RefID=ReferenceID, @Active=IsActive
    FROM Security.SystemUsers
    WHERE Username=@Username AND PasswordHash=HASHBYTES('SHA2_256',@Password);

    IF @UserID IS NULL BEGIN RAISERROR('Invalid username or password.',16,1); RETURN; END
    IF @Active = 0 BEGIN RAISERROR('Account is inactive.',16,1); RETURN; END

    UPDATE Security.SystemUsers SET LastLogin=GETDATE() WHERE UserID=@UserID;
    INSERT INTO Security.AuditLog (UserID,Action) VALUES (@UserID,'LOGIN');

    SELECT @UserID AS UserID, @Username AS Username, @Type AS UserType, @RefID AS ReferenceID;
END;
GO

CREATE OR ALTER PROCEDURE Security.usp_ChangePassword
    @UserID      INT,
    @OldPassword NVARCHAR(50),
    @NewPassword NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Security.SystemUsers WHERE UserID=@UserID AND PasswordHash=HASHBYTES('SHA2_256',@OldPassword))
    BEGIN RAISERROR('Incorrect old password.',16,1); RETURN; END

    UPDATE Security.SystemUsers SET PasswordHash=HASHBYTES('SHA2_256',@NewPassword) WHERE UserID=@UserID;
    INSERT INTO Security.AuditLog (UserID,Action) VALUES (@UserID,'PASSWORD_CHANGE');
    SELECT 'Password changed successfully.' AS Result;
END;
GO

CREATE OR ALTER PROCEDURE Security.usp_ResetPassword
    @AdminUserID INT,
    @TargetUserID INT,
    @NewPassword  NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    -- Only Admin or TrainingManager may reset
    IF NOT EXISTS (SELECT 1 FROM Security.SystemUsers WHERE UserID=@AdminUserID AND UserType IN ('Admin','TrainingManager') AND IsActive=1)
    BEGIN RAISERROR('Insufficient privileges.',16,1); RETURN; END

    UPDATE Security.SystemUsers SET PasswordHash=HASHBYTES('SHA2_256',@NewPassword) WHERE UserID=@TargetUserID;
    INSERT INTO Security.AuditLog (UserID,Action,TableName,RecordID) VALUES (@AdminUserID,'RESET_PASSWORD','SystemUsers',@TargetUserID);
    SELECT 'Password reset.' AS Result;
END;
GO


-- ============================================================
--TRIGGERS
-- ============================================================

------------------------------------------------------------
-- Validate ExamQuestions: total degree <= Course MaxDegree
------------------------------------------------------------
CREATE OR ALTER TRIGGER Exam.trg_ExamQuestions_ValidateDegrees
ON Exam.ExamQuestions
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ExamID INT;
    SELECT @ExamID = ExamID FROM inserted;

    DECLARE @SumDegrees  DECIMAL(6,2);
    DECLARE @MaxDegree   DECIMAL(6,2);
    DECLARE @ExamDegree  DECIMAL(6,2);

    SELECT @SumDegrees = SUM(Degree) FROM Exam.ExamQuestions WHERE ExamID = @ExamID;

    SELECT @MaxDegree  = c.MaxDegree,
           @ExamDegree = e.TotalDegree
    FROM Exam.Exams e
    JOIN Training.Classes cl ON e.ClassID = cl.ClassID
    JOIN Training.Courses  c  ON cl.CourseID = c.CourseID
    WHERE e.ExamID = @ExamID;

    IF @SumDegrees > @MaxDegree
    BEGIN
        RAISERROR('Total question degrees  exceed course max degree ',16,1);
    ROLLBACK TRANSACTION;
        RETURN;
    END

    IF @SumDegrees > @ExamDegree
    BEGIN
        RAISERROR('Total question degrees   exceed exam total degree ',16,1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;
GO

------------------------------------------------------------
--  Auto-grade MCQ and T/F answers on INSERT
------------------------------------------------------------
CREATE OR ALTER TRIGGER Exam.trg_StudentAnswers_AutoGrade
ON Exam.StudentAnswers
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE sa
    SET
        IsCorrect = CASE
            WHEN q.QuestionType = 'MCQ' THEN
                CASE WHEN qc.IsCorrect = 1 THEN 1 ELSE 0 END
            WHEN q.QuestionType = 'T_F' THEN
                CASE WHEN LTRIM(RTRIM(LOWER(sa.AnswerText))) = LOWER(q.CorrectAnswer) THEN 1 ELSE 0 END
            ELSE NULL   
        END,
        AwardedDegree = CASE
            WHEN q.QuestionType = 'MCQ' AND qc.IsCorrect = 1   THEN eq.Degree
            WHEN q.QuestionType = 'MCQ' AND (qc.IsCorrect = 0 OR qc.IsCorrect IS NULL) THEN 0
            WHEN q.QuestionType = 'T_F' AND LTRIM(RTRIM(LOWER(sa.AnswerText))) = LOWER(q.CorrectAnswer) THEN eq.Degree
            WHEN q.QuestionType = 'T_F' THEN 0
            ELSE NULL
        END
    FROM Exam.StudentAnswers sa
    INNER JOIN inserted i   ON sa.AnswerID  = i.AnswerID
    INNER JOIN Exam.Questions q  ON sa.QuestionID = q.QuestionID
    LEFT  JOIN Exam.QuestionChoices qc ON sa.ChoiceID = qc.ChoiceID
    INNER JOIN Exam.StudentExamAssignments sea ON sa.AssignmentID = sea.AssignmentID
    INNER JOIN Exam.ExamQuestions eq ON eq.ExamID = sea.ExamID AND eq.QuestionID = sa.QuestionID;
END;
GO

------------------------------------------------------------
--  Audit: log INSERT/UPDATE/DELETE on Students
------------------------------------------------------------
CREATE OR ALTER TRIGGER Training.trg_Students_Audit
ON Training.Students
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS(SELECT 1 FROM inserted) AND EXISTS(SELECT 1 FROM deleted)
    BEGIN
        INSERT INTO Security.AuditLog (Action, TableName, RecordID, OldValues, NewValues)
        SELECT 'UPDATE', 'Students', i.StudentID,
               'Name=' + d.FirstName + ' ' + d.LastName + '; Email=' + d.Email,
               'Name=' + i.FirstName + ' ' + i.LastName + '; Email=' + i.Email
        FROM inserted i JOIN deleted d ON i.StudentID = d.StudentID;
    END
    ELSE IF EXISTS(SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO Security.AuditLog (Action, TableName, RecordID, NewValues)
        SELECT 'INSERT','Students', StudentID,
               'Name=' + FirstName + ' ' + LastName + '; Email=' + Email
        FROM inserted;
    END
    ELSE
    BEGIN
        INSERT INTO Security.AuditLog (Action, TableName, RecordID, OldValues)
        SELECT 'DELETE','Students', StudentID,
               'Name=' + FirstName + ' ' + LastName
        FROM deleted;
    END
END;
GO

------------------------------------------------------------
--  Audit: log changes on Exams
------------------------------------------------------------
CREATE OR ALTER TRIGGER Exam.trg_Exams_Audit
ON Exam.Exams
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS(SELECT 1 FROM inserted) AND EXISTS(SELECT 1 FROM deleted)
        INSERT INTO Security.AuditLog (Action, TableName, RecordID, OldValues, NewValues)
        SELECT 'UPDATE','Exams', i.ExamID,
               'Title=' + d.ExamTitle + '; Published=' + CAST(d.IsPublished AS CHAR(1)),
               'Title=' + i.ExamTitle + '; Published=' + CAST(i.IsPublished AS CHAR(1))
        FROM inserted i JOIN deleted d ON i.ExamID = d.ExamID;
    ELSE IF EXISTS(SELECT 1 FROM inserted)
        INSERT INTO Security.AuditLog (Action, TableName, RecordID, NewValues)
        SELECT 'INSERT','Exams', ExamID, 'Title=' + ExamTitle FROM inserted;
    ELSE
        INSERT INTO Security.AuditLog (Action, TableName, RecordID, OldValues)
        SELECT 'DELETE','Exams', ExamID, 'Title=' + ExamTitle FROM deleted;
END;
GO

------------------------------------------------------------
--  Prevent editing a published exam's questions
------------------------------------------------------------
CREATE OR ALTER TRIGGER Exam.trg_ExamQuestions_NoEditPublished
ON Exam.ExamQuestions
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ExamID INT;
    SELECT @ExamID = COALESCE((SELECT TOP 1 ExamID FROM inserted),(SELECT TOP 1 ExamID FROM deleted));

    IF EXISTS (SELECT 1 FROM Exam.Exams WHERE ExamID = @ExamID AND IsPublished = 1)
    BEGIN
        RAISERROR('Cannot modify questions of a published exam. Unpublish first.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO



-- ============================================================
--  USER-DEFINED FUNCTIONS
-- ============================================================


------------------------------------------------------------
--   Scalar: Calculate student score for an assignment
------------------------------------------------------------
CREATE OR ALTER FUNCTION Exam.fn_CalculateStudentScore(@AssignmentID INT)
RETURNS DECIMAL(6,2)
AS
BEGIN
    DECLARE @Score DECIMAL(6,2);
    SELECT @Score = ISNULL(SUM(AwardedDegree), 0)
    FROM Exam.StudentAnswers
    WHERE AssignmentID = @AssignmentID AND AwardedDegree IS NOT NULL;
    RETURN @Score;
END;
GO

------------------------------------------------------------
--  Scalar: Can student access exam right now?
------------------------------------------------------------
CREATE OR ALTER FUNCTION Exam.fn_CanStudentAccessExam
(
    @StudentID INT,
    @ExamID    INT
)
RETURNS BIT
AS
BEGIN
    DECLARE @CanAccess BIT = 0;

    IF EXISTS (
        SELECT 1
        FROM Exam.StudentExamAssignments sea
        JOIN Exam.Exams e ON sea.ExamID = e.ExamID
        WHERE sea.StudentID = @StudentID
          AND sea.ExamID    = @ExamID
          AND sea.IsCompleted = 0
          AND e.IsPublished   = 1
          AND GETDATE() BETWEEN
              CAST(CAST(e.ExamDate AS NVARCHAR(10)) + ' ' + CAST(e.StartTime AS NVARCHAR(8)) AS DATETIME2)
          AND CAST(CAST(e.ExamDate AS NVARCHAR(10)) + ' ' + CAST(e.EndTime   AS NVARCHAR(8)) AS DATETIME2)
    )
        SET @CanAccess = 1;

    RETURN @CanAccess;
END;
GO

------------------------------------------------------------
--  Scalar helpers: full names
------------------------------------------------------------
CREATE OR ALTER FUNCTION Training.fn_StudentFullName(@StudentID INT)
RETURNS NVARCHAR(101)
AS
BEGIN
    DECLARE @N NVARCHAR(101);
    SELECT @N = FirstName + ' ' + LastName FROM Training.Students WHERE StudentID = @StudentID;
    RETURN @N;
END;
GO

CREATE OR ALTER FUNCTION Training.fn_InstructorFullName(@InstructorID INT)
RETURNS NVARCHAR(101)
AS
BEGIN
    DECLARE @N NVARCHAR(101);
    SELECT @N = FirstName + ' ' + LastName FROM Training.Instructors WHERE InstructorID = @InstructorID;
    RETURN @N;
END;
GO

------------------------------------------------------------
--  Get questions for a course + type
------------------------------------------------------------
CREATE OR ALTER FUNCTION Exam.fn_GetCourseQuestions
(
    @CourseID     INT,
    @QuestionType CHAR(3) = NULL   -- NULL = all types
)
RETURNS TABLE
AS
RETURN
(
    SELECT q.QuestionID, q.QuestionText, q.QuestionType,
           q.CorrectAnswer, q.Difficulty, q.IsActive,
           i.FirstName + ' ' + i.LastName AS CreatedBy,
           q.CreatedDate
    FROM Exam.Questions q
    JOIN Training.Instructors i ON q.CreatedByInstructor = i.InstructorID
    WHERE q.CourseID = @CourseID
      AND (@QuestionType IS NULL OR q.QuestionType = @QuestionType)
);
GO

-- ============================================================
--  SQL SERVER LOGINS / USERS / PERMISSIONS
-- ============================================================

USE master;
GO
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name='exam_admin')
    CREATE LOGIN exam_admin       WITH PASSWORD='Admin@ExamSys2024!';
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name='exam_manager')
    CREATE LOGIN exam_manager     WITH PASSWORD='Manager@ExamSys2024!';
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name='exam_instructor')
    CREATE LOGIN exam_instructor  WITH PASSWORD='Instructor@ExamSys2024!';
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name='exam_student')
    CREATE LOGIN exam_student     WITH PASSWORD='Student@ExamSys2024!';
GO

USE ExaminationSystemDB;
GO
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name='exam_admin')
    CREATE USER exam_admin      FOR LOGIN exam_admin;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name='exam_manager')
    CREATE USER exam_manager    FOR LOGIN exam_manager;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name='exam_instructor')
    CREATE USER exam_instructor FOR LOGIN exam_instructor;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name='exam_student')
    CREATE USER exam_student    FOR LOGIN exam_student;
GO

-- Admin: full control
ALTER ROLE db_owner ADD MEMBER exam_admin;
GO

-- Training Manager permissions
GRANT SELECT, INSERT, UPDATE ON SCHEMA::Training  TO exam_manager;
GRANT SELECT                  ON SCHEMA::Exam      TO exam_manager;
GRANT SELECT                  ON SCHEMA::Security  TO exam_manager;
GRANT EXECUTE ON Training.usp_AddBranch               TO exam_manager;
GRANT EXECUTE ON Training.usp_EditBranch               TO exam_manager;
GRANT EXECUTE ON Training.usp_AddTrack                 TO exam_manager;
GRANT EXECUTE ON Training.usp_EditTrack                TO exam_manager;
GRANT EXECUTE ON Training.usp_AddIntake                TO exam_manager;
GRANT EXECUTE ON Training.usp_AddInstructor            TO exam_manager;
GRANT EXECUTE ON Training.usp_AddStudent               TO exam_manager;
GRANT EXECUTE ON Training.usp_EditStudent              TO exam_manager;
GRANT EXECUTE ON Training.usp_AssignInstructorToClass  TO exam_manager;
GRANT EXECUTE ON Training.usp_SearchStudents           TO exam_manager;
GRANT EXECUTE ON Security.usp_Login                    TO exam_manager;
GRANT EXECUTE ON Security.usp_ChangePassword           TO exam_manager;
GRANT EXECUTE ON Security.usp_ResetPassword            TO exam_manager;
GO

-- Instructor permissions
GRANT SELECT, INSERT, UPDATE ON SCHEMA::Exam    TO exam_instructor;
GRANT SELECT ON Training.vw_StudentDetails       TO exam_instructor;
GRANT SELECT ON Training.vw_InstructorClasses    TO exam_instructor;
GRANT SELECT ON Exam.vw_QuestionPool             TO exam_instructor;
GRANT SELECT ON Exam.vw_ExamDetails              TO exam_instructor;
GRANT SELECT ON Exam.vw_StudentExamResults       TO exam_instructor;
GRANT SELECT ON Exam.vw_PendingTextReview        TO exam_instructor;
GRANT SELECT ON Exam.vw_ExamStatistics           TO exam_instructor;
GRANT SELECT ON Exam.vw_CourseQuestionCounts     TO exam_instructor;
GRANT EXECUTE ON Exam.usp_AddQuestion            TO exam_instructor;
GRANT EXECUTE ON Exam.usp_AddMCQChoices          TO exam_instructor;
GRANT EXECUTE ON Exam.usp_CreateExam             TO exam_instructor;
GRANT EXECUTE ON Exam.usp_AddRandomQuestionsToExam TO exam_instructor;
GRANT EXECUTE ON Exam.usp_AddManualQuestionToExam  TO exam_instructor;
GRANT EXECUTE ON Exam.usp_AssignStudentsToExam   TO exam_instructor;
GRANT EXECUTE ON Exam.usp_PublishExam            TO exam_instructor;
GRANT EXECUTE ON Exam.usp_ReviewTextAnswer       TO exam_instructor;
GRANT EXECUTE ON Exam.usp_FinalizeExamResult     TO exam_instructor;
GRANT EXECUTE ON Exam.usp_GetExamReport          TO exam_instructor;
GRANT EXECUTE ON Exam.usp_instructorSHOWExam     TO exam_instructor;
GRANT EXECUTE ON Exam.usp_SearchQuestions        TO exam_instructor;
GRANT EXECUTE ON Training.usp_SearchStudents     TO exam_instructor;
GRANT EXECUTE ON Security.usp_Login              TO exam_instructor;
GRANT EXECUTE ON Security.usp_ChangePassword     TO exam_instructor;
GO

-- Student permissions
GRANT EXECUTE ON Exam.usp_StudentStartExam      TO exam_student;
GRANT EXECUTE ON Exam.usp_StudentSHOWExam       TO exam_student;
GRANT EXECUTE ON Exam.usp_StudentSubmitAnswer   TO exam_student;
GRANT EXECUTE ON Exam.usp_StudentSubmitExam     TO exam_student;
GRANT EXECUTE ON Exam.usp_GetStudentResults     TO exam_student;
GRANT EXECUTE ON Security.usp_Login             TO exam_student;
GRANT EXECUTE ON Security.usp_ChangePassword    TO exam_student;
GO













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
