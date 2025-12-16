-- Migration: Initial Schema for Multi-tenant Kanban PM
-- Version: 20240101000000
-- Description: Core tables for workspaces, members, boards, columns, cards, and related entities

-- Enable required extensions
create extension if not exists "uuid-ossp";
create extension if not exists "pg_trgm"; -- For full-text search
create extension if not exists "pgcrypto"; -- For encryption

-- =====================================================
-- WORKSPACES (Tenants)
-- =====================================================

create table public.workspaces (
  id uuid primary key default uuid_generate_v4(),
  name text not null check (char_length(name) >= 1 and char_length(name) <= 100),
  slug text unique not null check (slug ~ '^[a-z0-9-]+$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.workspaces is 'Multi-tenant workspaces (organizations)';

-- =====================================================
-- WORKSPACE MEMBERS with Roles
-- =====================================================

create type workspace_role as enum ('owner', 'admin', 'member', 'viewer');

create table public.workspace_members (
  id uuid primary key default uuid_generate_v4(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role workspace_role not null default 'member',
  created_at timestamptz not null default now(),
  unique(workspace_id, user_id)
);

comment on table public.workspace_members is 'Workspace membership and roles';

-- =====================================================
-- BOARDS
-- =====================================================

create table public.boards (
  id uuid primary key default uuid_generate_v4(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  name text not null check (char_length(name) >= 1 and char_length(name) <= 100),
  description text,
  archived boolean not null default false,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.boards is 'Kanban boards within workspaces';

-- =====================================================
-- COLUMNS (with positioning)
-- =====================================================

create table public.columns (
  id uuid primary key default uuid_generate_v4(),
  board_id uuid not null references public.boards(id) on delete cascade,
  name text not null check (char_length(name) >= 1 and char_length(name) <= 50),
  position integer not null check (position >= 0),
  wip_limit integer check (wip_limit is null or wip_limit > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(board_id, position)
);

comment on table public.columns is 'Kanban columns with WIP limits';

-- =====================================================
-- CARDS (comprehensive fields)
-- =====================================================

create type card_priority as enum ('low', 'medium', 'high');

create table public.cards (
  id uuid primary key default uuid_generate_v4(),
  column_id uuid not null references public.columns(id) on delete cascade,
  title text not null check (char_length(title) >= 1 and char_length(title) <= 255),
  description text,
  position integer not null check (position >= 0),
  priority card_priority not null default 'medium',
  start_date date,
  due_date date,
  estimated_hours numeric(5,2) check (estimated_hours is null or estimated_hours >= 0),
  time_logged_hours numeric(5,2) default 0 check (time_logged_hours >= 0),
  archived boolean not null default false,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(column_id, position),
  check (start_date is null or due_date is null or start_date <= due_date)
);

comment on table public.cards is 'Kanban cards with rich fields';

-- =====================================================
-- CARD ASSIGNEES (many-to-many)
-- =====================================================

create table public.card_assignees (
  card_id uuid not null references public.cards(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  assigned_at timestamptz not null default now(),
  primary key (card_id, user_id)
);

comment on table public.card_assignees is 'Card assignments to users';

-- =====================================================
-- LABELS
-- =====================================================

create table public.labels (
  id uuid primary key default uuid_generate_v4(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  name text not null check (char_length(name) >= 1 and char_length(name) <= 50),
  color text not null check (color ~ '^#[0-9A-Fa-f]{6}$'),
  created_at timestamptz not null default now(),
  unique(workspace_id, name)
);

comment on table public.labels is 'Workspace-scoped labels for cards';

-- =====================================================
-- CARD LABELS (many-to-many)
-- =====================================================

create table public.card_labels (
  card_id uuid not null references public.cards(id) on delete cascade,
  label_id uuid not null references public.labels(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (card_id, label_id)
);

comment on table public.card_labels is 'Labels applied to cards';

-- =====================================================
-- CHECKLISTS
-- =====================================================

create table public.checklists (
  id uuid primary key default uuid_generate_v4(),
  card_id uuid not null references public.cards(id) on delete cascade,
  title text not null check (char_length(title) >= 1 and char_length(title) <= 100),
  position integer not null check (position >= 0),
  created_at timestamptz not null default now()
);

comment on table public.checklists is 'Checklists within cards';

-- =====================================================
-- CHECKLIST ITEMS
-- =====================================================

create table public.checklist_items (
  id uuid primary key default uuid_generate_v4(),
  checklist_id uuid not null references public.checklists(id) on delete cascade,
  text text not null check (char_length(text) >= 1),
  completed boolean not null default false,
  position integer not null check (position >= 0),
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  completed_by uuid references auth.users(id)
);

comment on table public.checklist_items is 'Individual checklist items';

-- =====================================================
-- COMMENTS (with mentions)
-- =====================================================

create table public.comments (
  id uuid primary key default uuid_generate_v4(),
  card_id uuid not null references public.cards(id) on delete cascade,
  user_id uuid not null references auth.users(id),
  content text not null check (char_length(content) >= 1),
  mentions uuid[] default array[]::uuid[],
  edited boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.comments is 'Card comments with @mentions';

-- =====================================================
-- ATTACHMENTS
-- =====================================================

create table public.attachments (
  id uuid primary key default uuid_generate_v4(),
  card_id uuid not null references public.cards(id) on delete cascade,
  uploaded_by uuid not null references auth.users(id),
  file_name text not null,
  file_size bigint not null check (file_size > 0),
  mime_type text not null,
  storage_path text not null,
  created_at timestamptz not null default now()
);

comment on table public.attachments is 'File attachments on cards';

-- =====================================================
-- ACTIVITY LOG
-- =====================================================

create type activity_type as enum (
  'card_created', 'card_updated', 'card_moved', 'card_archived', 'card_restored',
  'comment_created', 'comment_updated', 'comment_deleted',
  'checklist_created', 'checklist_item_completed', 'checklist_item_uncompleted',
  'label_added', 'label_removed',
  'assignee_added', 'assignee_removed',
  'attachment_added', 'attachment_removed'
);

create table public.activity_log (
  id uuid primary key default uuid_generate_v4(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  board_id uuid references public.boards(id) on delete cascade,
  card_id uuid references public.cards(id) on delete set null,
  user_id uuid not null references auth.users(id),
  activity_type activity_type not null,
  metadata jsonb,
  created_at timestamptz not null default now()
);

comment on table public.activity_log is 'Audit trail of all activities';

-- =====================================================
-- INVITATIONS
-- =====================================================

create type invitation_status as enum ('pending', 'accepted', 'declined', 'expired');

create table public.invitations (
  id uuid primary key default uuid_generate_v4(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  email text not null check (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  role workspace_role not null default 'member',
  invited_by uuid not null references auth.users(id),
  status invitation_status not null default 'pending',
  token text unique not null default encode(gen_random_bytes(32), 'hex'),
  expires_at timestamptz not null default (now() + interval '7 days'),
  created_at timestamptz not null default now()
);

comment on table public.invitations is 'Workspace invitation tokens';

-- =====================================================
-- WEBHOOKS
-- =====================================================

create table public.webhooks (
  id uuid primary key default uuid_generate_v4(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  url text not null check (url ~ '^https?://'),
  secret text not null default encode(gen_random_bytes(32), 'hex'),
  events text[] not null check (array_length(events, 1) > 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.webhooks is 'Workspace outbound webhooks';

-- =====================================================
-- PERFORMANCE INDEXES
-- =====================================================

create index idx_workspace_members_user on public.workspace_members(user_id);
create index idx_workspace_members_workspace on public.workspace_members(workspace_id);
create index idx_boards_workspace on public.boards(workspace_id);
create index idx_boards_archived on public.boards(archived) where not archived;
create index idx_columns_board on public.columns(board_id);
create index idx_columns_position on public.columns(board_id, position);
create index idx_cards_column on public.cards(column_id);
create index idx_cards_position on public.cards(column_id, position);
create index idx_cards_due_date on public.cards(due_date) where due_date is not null;
create index idx_cards_archived on public.cards(archived) where not archived;
create index idx_card_assignees_user on public.card_assignees(user_id);
create index idx_card_assignees_card on public.card_assignees(card_id);
create index idx_card_labels_card on public.card_labels(card_id);
create index idx_card_labels_label on public.card_labels(label_id);
create index idx_comments_card on public.comments(card_id);
create index idx_comments_mentions on public.comments using gin(mentions);
create index idx_attachments_card on public.attachments(card_id);
create index idx_activity_log_workspace on public.activity_log(workspace_id);
create index idx_activity_log_board on public.activity_log(board_id);
create index idx_activity_log_card on public.activity_log(card_id);
create index idx_activity_log_created_at on public.activity_log(created_at desc);
create index idx_invitations_token on public.invitations(token) where status = 'pending';
create index idx_invitations_email on public.invitations(email);

-- Full-text search indexes
create index idx_cards_title_trgm on public.cards using gin (title gin_trgm_ops);
create index idx_cards_description_trgm on public.cards using gin (description gin_trgm_ops);
create index idx_comments_content_trgm on public.comments using gin (content gin_trgm_ops);
