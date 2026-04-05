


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
