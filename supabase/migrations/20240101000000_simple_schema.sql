-- Simplified schema for single-user Kanban (matching source code structure)
-- Drop the complex multi-tenant schema and use simpler structure

-- Clean up existing tables if they exist
drop table if exists public.card_labels cascade;
drop table if exists public.card_assignees cascade;
drop table if exists public.checklist_items cascade;
drop table if exists public.checklists cascade;
drop table if exists public.attachments cascade;
drop table if exists public.comments cascade;
drop table if exists public.activity_log cascade;
drop table if exists public.invitations cascade;
drop table if exists public.webhooks cascade;
drop table if exists public.cards cascade;
drop table if exists public.columns cascade;
drop table if exists public.boards cascade;
drop table if exists public.labels cascade;
drop table if exists public.workspace_members cascade;
drop table if exists public.workspaces cascade;

drop type if exists workspace_role cascade;
drop type if exists card_priority cascade;
drop type if exists invitation_status cascade;
drop type if exists activity_type cascade;

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- Projects (like in source code)
create table public.projects (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  color text not null,
  created_at timestamptz not null default now()
);

-- Tasks (matching source code structure)
create table public.tasks (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  status text not null check (status in ('backlog', 'todo', 'in-progress', 'done')),
  priority text not null check (priority in ('low', 'medium', 'high')) default 'medium',
  due_date date,
  tags text[] default array[]::text[],
  project_id uuid references public.projects(id) on delete set null,
  subtasks jsonb default '[]'::jsonb,
  is_recurring boolean default false,
  recurrence_rule text check (recurrence_rule in ('none', 'daily', 'weekly', 'monthly')) default 'none',
  estimated_mins integer,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Indexes
create index idx_tasks_user on public.tasks(user_id);
create index idx_tasks_status on public.tasks(status);
create index idx_tasks_due_date on public.tasks(due_date);
create index idx_projects_user on public.projects(user_id);

-- Enable RLS
alter table public.projects enable row level security;
alter table public.tasks enable row level security;

-- RLS Policies - user can only see their own data
create policy "Users can view own projects"
  on public.projects for select
  using (auth.uid() = user_id);

create policy "Users can create own projects"
  on public.projects for insert
  with check (auth.uid() = user_id);

create policy "Users can update own projects"
  on public.projects for update
  using (auth.uid() = user_id);

create policy "Users can delete own projects"
  on public.projects for delete
  using (auth.uid() = user_id);

create policy "Users can view own tasks"
  on public.tasks for select
  using (auth.uid() = user_id);

create policy "Users can create own tasks"
  on public.tasks for insert
  with check (auth.uid() = user_id);

create policy "Users can update own tasks"
  on public.tasks for update
  using (auth.uid() = user_id);

create policy "Users can delete own tasks"
  on public.tasks for delete
  using (auth.uid() = user_id);

-- Auto-update updated_at
create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger update_tasks_updated_at
  before update on public.tasks
  for each row execute function update_updated_at();

-- Seed default projects
insert into public.projects (user_id, name, color)
select id, 'Personal', 'blue' from auth.users
on conflict do nothing;

insert into public.projects (user_id, name, color)
select id, 'Work', 'purple' from auth.users
on conflict do nothing;
