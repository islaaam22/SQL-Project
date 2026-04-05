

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


