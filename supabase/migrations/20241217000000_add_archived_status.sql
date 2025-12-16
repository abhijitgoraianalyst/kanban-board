ALTER TABLE public.tasks
DROP CONSTRAINT tasks_status_check;

ALTER TABLE public.tasks
ADD CONSTRAINT tasks_status_check
CHECK (status IN ('backlog', 'todo', 'in-progress', 'done', 'archived'));
