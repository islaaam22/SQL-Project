

USE ExaminationSystemDB;
GO


-- Branches
EXEC Training.usp_AddBranch 'Cairo Branch',       'Cairo, Nasr City';
EXEC Training.usp_AddBranch 'Alexandria Branch',  'Alexandria, Smouha';
EXEC Training.usp_AddBranch 'Giza Branch',        'Giza, Mohandeseen';
EXEC Training.usp_AddBranch 'FAYOUM Branch',        'FY, MASALA';
GO

-- Tracks (per branch)
EXEC Training.usp_AddTrack 'Software Development', 1;
EXEC Training.usp_AddTrack 'Data Science',         1;
EXEC Training.usp_AddTrack 'Cybersecurity',        1;
EXEC Training.usp_AddTrack 'Software Development', 2;
EXEC Training.usp_AddTrack 'Data Science',         2;
GO

-- Intakes
EXEC Training.usp_AddIntake 'Intake 43', '2024-01-15', '2024-07-15';
EXEC Training.usp_AddIntake 'Intake 44', '2024-07-01', '2025-01-15';
EXEC Training.usp_AddIntake 'Intake 45', '2025-01-15', NULL;
EXEC Training.usp_AddIntake 'Intake 46', '2026-01-15', NULL;
GO

-- Courses
INSERT INTO Training.Courses (CourseName, Description, MaxDegree, MinDegree) VALUES
('SQL Server Fundamentals', 'T-SQL, database design, stored procedures and query optimization', 100, 50),
('C# Programming',          'OOP with C# and .NET: classes, inheritance, interfaces, LINQ',    100, 50),
('Data Structures',         'Arrays, linked lists, stacks, queues, trees, graphs',             100, 60),
('Web Development',         'HTML5, CSS3, JavaScript ES6, Bootstrap 5',                        100, 50),
('Python for Data Science', 'Python, NumPy, Pandas, Matplotlib, Scikit-learn',                100, 50);
GO

-- Instructors
EXEC Training.usp_AddInstructor 'Ahmed',  'Hassan',  'ahmed.hassan@itians.edu',  '01012345678', 'ahmed_h',   'Pass@123';
EXEC Training.usp_AddInstructor 'Sara',   'Mohamed', 'sara.mohamed@itians.edu',  '01098765432', 'sara_m',    'Pass@123';
EXEC Training.usp_AddInstructor 'Khaled', 'Ali',     'khaled.ali@itians.edu',    '01123456789', 'khaled_a',  'Pass@123';
GO


-- Classes: assign instructors to courses/intakes/branches/tracks
-- CourseID, InstructorID, IntakeID, BranchID, TrackID, AcademicYear
EXEC Training.usp_AssignInstructorToClass 1, 1, 1, 1, 1, '2024-2025'; -- SQL / Ahmed   / Cairo SW
EXEC Training.usp_AssignInstructorToClass 2, 1, 1, 1, 1, '2024-2025'; -- C#  / Ahmed   / Cairo SW
EXEC Training.usp_AssignInstructorToClass 3, 2, 1, 1, 1, '2024-2025'; -- DS  / Sara    / Cairo SW
EXEC Training.usp_AssignInstructorToClass 4, 3, 1, 1, 1, '2024-2025'; -- Web / Khaled  / Cairo SW
EXEC Training.usp_AssignInstructorToClass 5, 2, 1, 1, 2, '2024-2025'; -- Py  / Sara    / Cairo DataSci
GO

-- Students
EXEC Training.usp_AddStudent 'Mohamed','Youssef','m.youssef@student.edu','01011111111','2002-05-15','30205151234561',1,1,1,'moh_y',   'Std@Pass1';
EXEC Training.usp_AddStudent 'Nour',   'Ahmed',  'n.ahmed@student.edu',  '01022222222','2003-03-20','30303201234562',1,1,1,'nour_a',  'Std@Pass2';
EXEC Training.usp_AddStudent 'Omar',   'Ibrahim','o.ibrahim@student.edu','01033333333','2002-11-10','30211101234563',1,1,1,'omar_i',  'Std@Pass3';
EXEC Training.usp_AddStudent 'Yasmin','Hassan',  'y.hassan@student.edu', '01044444444','2003-07-25','30307251234564',1,1,1,'yasmin_h','Std@Pass4';
EXEC Training.usp_AddStudent 'Ali',   'Mahmoud', 'a.mahmoud@student.edu','01055555555','2002-09-08','30209081234565',1,1,1,'ali_m',   'Std@Pass5';
GO

-- ─── SQL Server Questions (CourseID=1, InstructorID=1) ───

-- MCQ questions
EXEC Exam.usp_AddQuestion 1,1,'Which SQL command retrieves data from a table?','MCQ',NULL,1;
EXEC Exam.usp_AddMCQChoices 1,'SELECT',1,'INSERT',0,'UPDATE',0,'DELETE',0;

EXEC Exam.usp_AddQuestion 1,1,'Which SQL command INSERT data TO a table?','MCQ',NULL,1;

EXEC Exam.usp_AddMCQChoices 1007,'SELECT',0,'INSERT',1,'UPDATE',0,'DELETE',0;



EXEC Exam.usp_AddQuestion 1,1,'What does DDL stand for?','MCQ',NULL,1;
EXEC Exam.usp_AddMCQChoices 2,'Data Definition Language',1,'Data Display Language',0,'Data Deletion Language',0,'Dynamic Data Language',0;

EXEC Exam.usp_AddQuestion 1,1,'Which JOIN returns all rows from both tables including unmatched rows?','MCQ',NULL,2;
EXEC Exam.usp_AddMCQChoices 3,'INNER JOIN',0,'LEFT JOIN',0,'FULL OUTER JOIN',1,'CROSS JOIN',0;


EXEC Exam.usp_AddQuestion 1,1,'Which clause filters GROUPED results?','MCQ',NULL,2;
EXEC Exam.usp_AddMCQChoices 4,'WHERE',0,'HAVING',1,'GROUP BY',0,'ORDER BY',0;

EXEC Exam.usp_AddQuestion 1,1,'What constraint ensures column values are unique and NOT NULL?','MCQ',NULL,2;
EXEC Exam.usp_AddMCQChoices 5,'UNIQUE',0,'FOREIGN KEY',0,'PRIMARY KEY',1,'CHECK',0;

EXEC Exam.usp_AddQuestion 1,1,'Which function counts all rows including NULLs?','MCQ',NULL,1;
EXEC Exam.usp_AddMCQChoices 6,'COUNT(column)',0,'COUNT(*)',1,'SUM(1)',0,'COUNT(DISTINCT column)',0;



-- T/F questions
EXEC Exam.usp_AddQuestion 1,1,'A PRIMARY KEY can contain NULL values.','T_F','False',1;
EXEC Exam.usp_AddQuestion 1,1,'SQL Server is case-sensitive by default for data comparisons.','T_F','False',1;
EXEC Exam.usp_AddQuestion 1,1,'A FOREIGN KEY must reference a PRIMARY KEY or UNIQUE column.','T_F','True',2;
EXEC Exam.usp_AddQuestion 1,1,'The HAVING clause can be used without GROUP BY.','T_F','False',2;
EXEC Exam.usp_AddQuestion 1,1,'A stored procedure can return a result set.','T_F','True',2;
EXEC Exam.usp_AddQuestion 1,1,'Indexes always speed up both SELECT and INSERT operations.','T_F','False',3;


-- TXT questions
EXEC Exam.usp_AddQuestion 1,1,'What is database normalization? Explain briefly.','TXT','normalization is the process of organizing a database to reduce redundancy and ensure data integrity',3;
EXEC Exam.usp_AddQuestion 1,1,'Explain the difference between WHERE and HAVING clauses.','TXT','WHERE filters rows before grouping while HAVING filters groups after GROUP BY',3;
EXEC Exam.usp_AddQuestion 1,1,'What is a deadlock in SQL Server?','TXT','deadlock occurs when two transactions block each other by each holding a lock the other needs',3;
GO

-- ─── C# Questions (CourseID=2, InstructorID=1) ───
EXEC Exam.usp_AddQuestion 2,1,'Which keyword prevents class inheritance in C#?','MCQ',NULL,2;
EXEC Exam.usp_AddMCQChoices 16,'abstract',0,'sealed',1,'static',0,'readonly',0;

EXEC Exam.usp_AddQuestion 2,1,'What does the "virtual" keyword enable?','MCQ',NULL,2;
EXEC Exam.usp_AddMCQChoices 17,'Compile-time binding',0,'Method overriding in derived classes',1,'Private access only',0,'Static method calls',0;

EXEC Exam.usp_AddQuestion 2,1,'C# supports multiple inheritance through classes.','T_F','False',2;
EXEC Exam.usp_AddQuestion 2,1,'An interface can have a default method implementation in C# 8+.','T_F','True',3;
EXEC Exam.usp_AddQuestion 2,1,'Explain polymorphism in OOP.','TXT','polymorphism allows objects of different types to be treated as objects of a common base type',3;
GO

-- ─── Data Structures Questions (CourseID=3, InstructorID=2) ───
EXEC Exam.usp_AddQuestion 3,2,'What is the time complexity of binary search?','MCQ',NULL,2;
EXEC Exam.usp_AddMCQChoices 21,'O(n)',0,'O(log n)',1,'O(n²)',0,'O(1)',0;

EXEC Exam.usp_AddQuestion 3,2,'Which data structure uses LIFO order?','MCQ',NULL,1;
EXEC Exam.usp_AddMCQChoices 22,'Queue',0,'Stack',1,'LinkedList',0,'Tree',0;

EXEC Exam.usp_AddQuestion 3,2,'A queue follows LIFO (Last In, First Out) order.','T_F','False',1;
EXEC Exam.usp_AddQuestion 3,2,'A binary tree node can have at most 2 children.','T_F','True',1;
EXEC Exam.usp_AddQuestion 3,2,'Explain the difference between a stack and a queue.','TXT','stack follows LIFO order while queue follows FIFO first in first out order',2;
GO

-- ─── Create SQL Server Midterm Exam ───
EXEC Exam.usp_CreateExam
    'SQL Server Midterm', 'Exam',
    1,  -- ClassID (SQL/Ahmed/Cairo/SW/Intake43)
    1,  -- InstructorID (Ahmed)
    '2025-03-20', '10:00', '12:00', 120, 60,
    'No books or phones allowed';
GO


EXEC Exam.usp_CreateExam
    'SQL Server NEW EXAM', 'Exam',
    1,  -- ClassID (SQL/Ahmed/Cairo/SW/Intake43)
    1,  -- InstructorID (Ahmed)
    '2026-03-29', '6:00', '12:00', 120, 60,
    'No books or phones allowed';
GO

EXEC Exam.usp_CreateExam
    'SQL Server EXAM TEST 4', 'Exam',
    1,  -- ClassID (SQL/Ahmed/Cairo/SW/Intake43)
    1,  -- InstructorID (Ahmed)
    '2026-03-30', '22:00', '22:59', 120, 60,
    'No books or phones allowed';
GO




-- Add questions (3 MCQ @ 5pts, 3 T/F @ 5pts, 1 TXT @ 15pts = 45)
EXEC Exam.usp_AddRandomQuestionsToExam 1, 1, 3, 3, 1, 5.00, 5.00, 15.00;
GO
EXEC Exam.usp_AddRandomQuestionsToExam 1002, 1, 3, 3, 1, 5.00, 5.00, 15.00;
GO
EXEC Exam.usp_AddRandomQuestionsToExam 1003, 1, 3, 3, 1, 5.00, 5.00, 15.00;
GO
EXEC Exam.usp_AddRandomQuestionsToExam 1004, 1, 1, 1, 1, 15.00, 15.00, 15.00;
GO

EXEC Exam.usp_instructorSHOWExam 1,1004;
EXEC EXAM.usp_SearchQuestions @SEARCHTEXT='SQL';

EXEC Exam.usp_AddManualQuestionToExam 1004,1,8,15;



-- Assign all 5 students to the exam
 
EXEC Exam.usp_AssignStudentsToExam 1, 1, '1,2,3,4,5';
GO
EXEC Exam.usp_AssignStudentsToExam 1002, 1, '1,2,3,4,5';
GO
EXEC Exam.usp_AssignStudentsToExam 1003, 1, '1,2,3,4,5';
GO
EXEC Exam.usp_AssignStudentsToExam 1004, 1, '1,2,3,4,5';
GO

-- Publish the exam
EXEC Exam.usp_PublishExam 1, 1;
GO
EXEC Exam.usp_PublishExam 1002, 1;
GO
EXEC Exam.usp_PublishExam 1003, 1;
GO
EXEC Exam.usp_PublishExam 1004, 1;
GO


-- ─── Create C# Quiz ───
EXEC Exam.usp_CreateExam
    'C# OOP Quick Quiz', 'Exam',
    2, 1,
    '2025-03-25', '09:00', '10:00', 60, 30,
    NULL;
GO

EXEC Exam.usp_AddRandomQuestionsToExam 2, 1, 2, 2, 1, 5.00, 5.00, 10.00;
EXEC Exam.usp_AssignStudentsToExam 2, 1, '1,2,3';
EXEC Exam.usp_PublishExam 2, 1;
GO



--============STUDENT ANSWER==================================

UPDATE Exam.Exams
SET ExamDate  = CAST(GETDATE() AS DATE),
    EndTime   = CAST(DATEADD(HOUR,1, GETDATE()) AS TIME),
    StartTime = CAST(DATEADD(MINUTE,-5, GETDATE()) AS TIME),
WHERE ExamID = 1004;   



EXEC EXAM.usp_StudentStartExam 1,1004;


EXEC Exam.usp_StudentSHOWExam 1,1002;
EXEC Exam.usp_StudentSHOWExam 1,1003;


EXEC Exam.usp_StudentSubmitAnswer 1,1004,1003,1,NULL;
EXEC EXAM.usp_StudentSubmitAnswer 1,1004, 11,NULL,'FALSE'
EXEC EXAM.usp_StudentSubmitAnswer 1,1004, 8,NULL,'FALSE'
EXEC EXAM.usp_StudentSubmitAnswer 1,1004, 1002,NULL,'QUERY LANGUAGE'


EXEC EXAM.usp_StudentSubmitExam 1,1004;





-- INSTRUCTOR REVIEW AND FINALIZE EXAM
--===========================



EXEC Exam.usp_GetExamReport 1004,1;

EXEC EXAM.usp_ReviewTextAnswer  17,1,1,15;


EXEC Exam.usp_GetExamReport 1004,1;
























SELECT * FROM EXAM.ExamQuestions EQ JOIN EXAM.Questions Q ON Q.QuestionID=EQ.QuestionID WHERE ExamID = 1002;
SELECT * FROM EXAM.ExamQuestions EQ JOIN EXAM.Questions Q ON Q.QuestionID=EQ.QuestionID JOIN EXAM.StudentAnswers SA ON EQ.QuestionID=SA.QuestionID WHERE ExamID = 1002;

SELECT * FROM exam.vw_ExamDetails