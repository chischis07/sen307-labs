use sen307_14752;

-- Task 1. Count the students enrolled in each course, grouped by course. Include courses with zero students.
select c.course_title, count(e.student_id) as total_students 
from Course c
left join Enrolment e on c.course_id = e.course_id
group by c.course_title;
-- Why does LEFT JOIN with COUNT(e.student_id) give 0 rather than 1 for an empty course? 
-- Answer: Though my table has no empty values for students in a particukar course, should there have 
-- been a course without students, the value for the count function would have been 0, because the 
-- count function returns the counted number of the numeric values in the specified column. 
-- But because an empty course would only have the value 'null', that would mean there's no value to be 
-- counted, Hence, resulting in a total count of 0.


-- Task 2. Find the courses with more than a given number of students, using HAVING. Try thresholds of 3, 5 and 7.
select c.course_title, count(e.student_id) as total_students 
from Course c
left join Enrolment e on e.course_id = c.course_id
group by c.course_title
having count(e.student_id) > 7;


-- Task 3. Calculate the average number of courses taken per student, including students with zero courses.
select round(avg(course_count), 2) as avg_courses_per_student
FROM (
    SELECT s.student_id, COUNT(e.enrolment_id) AS course_count
    FROM Student s
    LEFT JOIN Enrolment e ON s.student_id = e.student_id
    GROUP BY s.student_id
) AS per_student;


-- Task 4: Find the students who are not enrolled in any course.
SELECT s.student_id, s.full_name
FROM Student s
WHERE s.student_id NOT IN (
    SELECT DISTINCT student_id FROM Enrolment
);

-- Task 5 (correlated subquery). For each department, find the student with the highest number of enrolments. Ties are allowed.
SELECT d.dept_name, s.full_name,
    (SELECT COUNT(*) FROM Enrolment e WHERE e.student_id = s.student_id) AS courses
FROM Student s
JOIN Department d ON s.dept_id = d.dept_id
WHERE (SELECT COUNT(*) FROM Enrolment e WHERE e.student_id = s.student_id)
    = (
        SELECT MAX(cnt)
        FROM (
            SELECT COUNT(*) AS cnt
            FROM Enrolment e2
            JOIN Student s2 ON e2.student_id = s2.student_id
            WHERE s2.dept_id = s.dept_id
        ) AS dept_counts
    )
ORDER BY d.dept_name;



