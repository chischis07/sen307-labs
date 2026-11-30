use sen307_14752;

-- Views 
create or replace view student_course_summary as
select s.student_id, s.matric_no, s.full_name,
       count(e.course_id) as total_courses
from Student s
left join Enrolment e on s.student_id = e.student_id
group by s.student_id, s.matric_no, s.full_name;

-- view all students ordered by course count
select * from student_course_summary order by total_courses desc;

-- listing only students with 3 or more courses
select * from student_course_summary
where total_courses >= 3
order by total_courses desc;

/*
why a view is better than copying the same join into every query:
1. single source of truth & maintainability: if the join condition or underlying
   table structure changes, you only update the view definition once instead of
   hunting down and editing every query across your application.
2. consistency: every developer or report querying the view uses the exact same
   aggregation logic (such as left join + count(e.course_id)), preventing subtle
   calculation bugs.
3. readability & simplicity: complex multi-table joins and groupings are hidden
   behind a clean virtual table name, making downstream filtering much simpler.
*/



-- Stored procedures
 drop procedure if exists enroll_student;

delimiter //

create procedure enroll_student (in p_student_id int, in p_course_id int)
begin
    if not exists (
        select 1 from Enrolment
        where student_id = p_student_id and course_id = p_course_id
    ) then
        insert into Enrolment (student_id, course_id)
        values (p_student_id, p_course_id);
        select 'Enrolment successful' as message;
    else
        select 'Student is already registered for this course' as message;
    end if;
end //

delimiter ;


-- testing a valid call
call enroll_student(19, 2);

-- the duplicate call
call enroll_student(19, 2);




-- triggers
drop trigger if exists trg_enrolment_capacity;

delimiter //

create trigger trg_enrolment_capacity
before insert on Enrolment
for each row
begin
    declare current_count int;

    select count(*) into current_count
    from Enrolment
    where course_id = new.course_id
      and academic_session = new.academic_session;

    if current_count >= 40 then
        signal sqlstate '45000'
        set message_text = 'Enrolment rejected: course has reached its maximum capacity of 40 students';
    end if;
end //

delimiter ;


-- creating 40 temporary students
set session cte_max_recursion_depth = 1000;

insert into Student (matric_no, full_name)
with recursive seq (n) as (
    select 1
    union all
    select n + 1 from seq where n < 40
)
select concat('CAP', lpad(n, 4, '0')), concat('Capacity Test ', n) from seq;


-- filling course 3 to be excatly 40 students
set @needed = 40 - (select count(*) from Enrolment where course_id = 3);

prepare fill from
    'insert into Enrolment (student_id, course_id)
     select student_id, 3 from Student
     where matric_no like ''CAP%'' order by student_id limit ?';

execute fill using @needed;
deallocate prepare fill;


-- verifying that course 3 now has the exact 40 students
select count(*) as students_in_course_3 from Enrolment where course_id = 3;

-- insert a 41st test student not yet in course 3
insert into Student (matric_no, full_name)
values ('CAP0041', 'Capacity Test 41');

-- now call the procedure for CAP0041 (this will fire the trigger and raise Error 1644)
call enroll_student((select student_id from Student where matric_no = 'CAP0041'), 3);






-- 1. fill course 3 up to exactly 40 students using CAP students not yet in course 3
set @needed = 40 - (select count(*) from Enrolment where course_id = 3);

prepare fill from
    'insert into Enrolment (student_id, course_id)
     select student_id, 3 from Student
     where matric_no like ''CAP%''
       and student_id not in (select student_id from Enrolment where course_id = 3)
     order by student_id limit ?';

execute fill using @needed;
deallocate prepare fill;

-- verify it now says 40
select count(*) as students_in_course_3 from Enrolment where course_id = 3;

-- 2. create one extra student (CAP0042) who isn't enrolled yet
insert into Student (matric_no, full_name)
values ('CAP0042', 'Capacity Test 42');

-- 3. attempt the 41st enrolment — Error 1644 will fire now!
call enroll_student((select student_id from Student where matric_no = 'CAP0042'), 3);