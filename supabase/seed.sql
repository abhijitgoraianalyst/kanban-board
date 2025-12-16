-- Seed data for demo workspace
-- Run with: supabase db seed

-- Note: This seed assumes you have created a user via Supabase Auth
-- Replace 'demo@example.com' with an actual user email

-- Create demo workspace
insert into public.workspaces (id, name, slug)
values 
  ('00000000-0000-0000-0000-000000000001', 'Demo Workspace', 'demo-workspace')
on conflict (id) do nothing;

-- Create demo labels
insert into public.labels (workspace_id, name, color)
values
  ('00000000-0000-0000-0000-000000000001', 'Bug', '#ef4444'),
  ('00000000-0000-0000-0000-000000000001', 'Feature', '#3b82f6'),
  ('00000000-0000-0000-0000-000000000001', 'Enhancement', '#10b981'),
  ('00000000-0000-0000-0000-000000000001', 'Documentation', '#8b5cf6'),
  ('00000000-0000-0000-0000-000000000001', 'Urgent', '#f59e0b')
on conflict (workspace_id, name) do nothing;

-- Create demo board
insert into public.boards (id, workspace_id, name, description, created_by)
select 
  '00000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000001',
  'Product Roadmap',
  'Main product development board',
  id
from auth.users
limit 1
on conflict (id) do nothing;

-- Create columns
insert into public.columns (board_id, name, position, wip_limit)
values
  ('00000000-0000-0000-0000-000000000002', 'Backlog', 0, null),
  ('00000000-0000-0000-0000-000000000002', 'To Do', 1, 5),
  ('00000000-0000-0000-0000-000000000002', 'In Progress', 2, 3),
  ('00000000-0000-0000-0000-000000000002', 'Done', 3, null)
on conflict (board_id, position) do nothing;

-- Create sample cards
insert into public.cards (column_id, title, description, position, priority, due_date, created_by)
select 
  (select id from public.columns where board_id = '00000000-0000-0000-0000-000000000002' and position = 0),
  'Set up authentication system',
  'Implement Supabase Auth with email/password and OAuth providers',
  0,
  'high',
  current_date + 7,
  id
from auth.users limit 1
on conflict (column_id, position) do nothing;

insert into public.cards (column_id, title, description, position, priority, due_date, created_by)
select 
  (select id from public.columns where board_id = '00000000-0000-0000-0000-000000000002' and position = 1),
  'Design landing page',
  'Create responsive landing page with dark mode support',
  0,
  'medium',
  current_date + 14,
  id
from auth.users limit 1
on conflict (column_id, position) do nothing;

insert into public.cards (column_id, title, description, position, priority, created_by)
select 
  (select id from public.columns where board_id = '00000000-0000-0000-0000-000000000002' and position = 2),
  'Implement drag-and-drop',
  'Add DnD Kit for card reordering',
  0,
  'high',
  id
from auth.users limit 1
on conflict (column_id, position) do nothing;

insert into public.cards (column_id, title, description, position, priority, created_by)
select 
  (select id from public.columns where board_id = '00000000-0000-0000-0000-000000000002' and position = 3),
  'Project setup complete',
  'Next.js, TypeScript, and Tailwind configured',
  0,
  'low',
  id
from auth.users limit 1
on conflict (column_id, position) do nothing;
