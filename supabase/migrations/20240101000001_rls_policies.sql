-- Migration: Row-Level Security Policies
-- Version: 20240101000001
-- Description: Comprehensive RLS policies for multi-tenant isolation

-- =====================================================
-- ENABLE RLS ON ALL TABLES
-- =====================================================

alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.boards enable row level security;
alter table public.columns enable row level security;
alter table public.cards enable row level security;
alter table public.card_assignees enable row level security;
alter table public.labels enable row level security;
alter table public.card_labels enable row level security;
alter table public.checklists enable row level security;
alter table public.checklist_items enable row level security;
alter table public.comments enable row level security;
alter table public.attachments enable row level security;
alter table public.activity_log enable row level security;
alter table public.invitations enable row level security;
alter table public.webhooks enable row level security;

-- =====================================================
-- HELPER FUNCTIONS
-- =====================================================

-- Check if user is member of workspace
create or replace function public.is_workspace_member(workspace_id uuid)
returns boolean as $$
  select exists (
    select 1 from public.workspace_members
    where workspace_members.workspace_id = $1
    and workspace_members.user_id = auth.uid()
  );
$$ language sql security definer stable;

comment on function public.is_workspace_member is 'Check if current user is member of workspace';

-- Get user role in workspace
create or replace function public.get_user_role(workspace_id uuid)
returns workspace_role as $$
  select role from public.workspace_members
  where workspace_members.workspace_id = $1
  and workspace_members.user_id = auth.uid()
  limit 1;
$$ language sql security definer stable;

comment on function public.get_user_role is 'Get current user role in workspace';

-- Get workspace ID for a board
create or replace function public.get_board_workspace_id(board_id uuid)
returns uuid as $$
  select workspace_id from public.boards where id = $1;
$$ language sql security definer stable;

-- Get workspace ID for a card
create or replace function public.get_card_workspace_id(card_id uuid)
returns uuid as $$
  select boards.workspace_id 
  from public.cards
  join public.columns on columns.id = cards.column_id
  join public.boards on boards.id = columns.board_id
  where cards.id = $1;
$$ language sql security definer stable;

-- =====================================================
-- WORKSPACES POLICIES
-- =====================================================

-- Members can view their workspaces
create policy "Members can view workspace"
  on public.workspaces for select
  using (public.is_workspace_member(id));

-- Members can create workspaces (they become owners automatically via trigger)
create policy "Users can create workspaces"
  on public.workspaces for insert
  with check (true);

-- Owners can update workspace
create policy "Owners can update workspace"
  on public.workspaces for update
  using (public.get_user_role(id) = 'owner');

-- Owners can delete workspace
create policy "Owners can delete workspace"
  on public.workspaces for delete
  using (public.get_user_role(id) = 'owner');

-- =====================================================
-- WORKSPACE MEMBERS POLICIES
-- =====================================================

-- Members can view workspace members
create policy "Members can view workspace members"
  on public.workspace_members for select
  using (public.is_workspace_member(workspace_id));

-- System can add members (via invitations or triggers)
create policy "System can add members"
  on public.workspace_members for insert
  with check (true);

-- Admins+ can update member roles
create policy "Admins can update members"
  on public.workspace_members for update
  using (
    public.get_user_role(workspace_id) in ('owner', 'admin')
    and (
      -- Cannot demote yourself if you're the only owner
      user_id != auth.uid() or
      role != 'owner' or
      exists (
        select 1 from public.workspace_members wm
        where wm.workspace_id = workspace_members.workspace_id
        and wm.role = 'owner'
        and wm.user_id != auth.uid()
      )
    )
  );

-- Members can leave workspace, admins+ can remove members
create policy "Members can leave, admins can remove"
  on public.workspace_members for delete
  using (
    user_id = auth.uid() or
    public.get_user_role(workspace_id) in ('owner', 'admin')
  );

-- =====================================================
-- BOARDS POLICIES
-- =====================================================

-- Members can view boards
create policy "Members can view boards"
  on public.boards for select
  using (public.is_workspace_member(workspace_id));

-- Members+ can create boards
create policy "Members can create boards"
  on public.boards for insert
  with check (
    public.is_workspace_member(workspace_id)
    and public.get_user_role(workspace_id) in ('owner', 'admin', 'member')
  );

-- Members+ can update boards
create policy "Members can update boards"
  on public.boards for update
  using (
    public.is_workspace_member(workspace_id)
    and public.get_user_role(workspace_id) in ('owner', 'admin', 'member')
  );

-- Admins+ can delete boards
create policy "Admins can delete boards"
  on public.boards for delete
  using (
    public.is_workspace_member(workspace_id)
    and public.get_user_role(workspace_id) in ('owner', 'admin')
  );

-- =====================================================
-- COLUMNS POLICIES
-- =====================================================

-- Members can view columns
create policy "Members can view columns"
  on public.columns for select
  using (
    exists (
      select 1 from public.boards
      where boards.id = columns.board_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

-- Members+ can create columns
create policy "Members can create columns"
  on public.columns for insert
  with check (
    exists (
      select 1 from public.boards
      where boards.id = columns.board_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- Members+ can update columns
create policy "Members can update columns"
  on public.columns for update
  using (
    exists (
      select 1 from public.boards
      where boards.id = columns.board_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- Members+ can delete columns
create policy "Members can delete columns"
  on public.columns for delete
  using (
    exists (
      select 1 from public.boards
      where boards.id = columns.board_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- =====================================================
-- CARDS POLICIES
-- =====================================================

-- Members can view cards
create policy "Members can view cards"
  on public.cards for select
  using (
    exists (
      select 1 from public.columns
      join public.boards on boards.id = columns.board_id
      where columns.id = cards.column_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

-- Members+ can create cards
create policy "Members can create cards"
  on public.cards for insert
  with check (
    exists (
      select 1 from public.columns
      join public.boards on boards.id = columns.board_id
      where columns.id = cards.column_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- Members+ can update cards
create policy "Members can update cards"
  on public.cards for update
  using (
    exists (
      select 1 from public.columns
      join public.boards on boards.id = columns.board_id
      where columns.id = cards.column_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- Members+ can delete cards
create policy "Members can delete cards"
  on public.cards for delete
  using (
    exists (
      select 1 from public.columns
      join public.boards on boards.id = columns.board_id
      where columns.id = cards.column_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- =====================================================
-- CARD ASSIGNEES POLICIES
-- =====================================================

-- Inherit card policies for card_assignees
create policy "Members can view assignees"
  on public.card_assignees for select
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = card_assignees.card_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

create policy "Members can manage assignees"
  on public.card_assignees for all
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = card_assignees.card_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- =====================================================
-- LABELS POLICIES
-- =====================================================

create policy "Members can view labels"
  on public.labels for select
  using (public.is_workspace_member(workspace_id));

create policy "Members can create labels"
  on public.labels for insert
  with check (
    public.is_workspace_member(workspace_id)
    and public.get_user_role(workspace_id) in ('owner', 'admin', 'member')
  );

create policy "Members can update labels"
  on public.labels for update
  using (
    public.is_workspace_member(workspace_id)
    and public.get_user_role(workspace_id) in ('owner', 'admin', 'member')
  );

create policy "Members can delete labels"
  on public.labels for delete
  using (
    public.is_workspace_member(workspace_id)
    and public.get_user_role(workspace_id) in ('owner', 'admin', 'member')
  );

-- =====================================================
-- CARD LABELS POLICIES
-- =====================================================

create policy "Members can view card labels"
  on public.card_labels for select
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = card_labels.card_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

create policy "Members can manage card labels"
  on public.card_labels for all
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = card_labels.card_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- =====================================================
-- CHECKLISTS AND CHECKLIST ITEMS POLICIES
-- =====================================================

create policy "Members can view checklists"
  on public.checklists for select
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = checklists.card_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

create policy "Members can manage checklists"
  on public.checklists for all
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = checklists.card_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

create policy "Members can view checklist items"
  on public.checklist_items for select
  using (
    exists (
      select 1 from public.checklists
      join public.cards on cards.id = checklists.card_id
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where checklists.id = checklist_items.checklist_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

create policy "Members can manage checklist items"
  on public.checklist_items for all
  using (
    exists (
      select 1 from public.checklists
      join public.cards on cards.id = checklists.card_id
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where checklists.id = checklist_items.checklist_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

-- =====================================================
-- COMMENTS POLICIES
-- =====================================================

create policy "Members can view comments"
  on public.comments for select
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = comments.card_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

create policy "Members can create comments"
  on public.comments for insert
  with check (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = comments.card_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

create policy "Authors can update their comments"
  on public.comments for update
  using (user_id = auth.uid());

create policy "Authors and admins can delete comments"
  on public.comments for delete
  using (
    user_id = auth.uid()
    or public.get_user_role(public.get_card_workspace_id(card_id)) in ('owner', 'admin')
  );

-- =====================================================
-- ATTACHMENTS POLICIES  
-- =====================================================

create policy "Members can view attachments"
  on public.attachments for select
  using (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = attachments.card_id
      and public.is_workspace_member(boards.workspace_id)
    )
  );

create policy "Members can upload attachments"
  on public.attachments for insert
  with check (
    exists (
      select 1 from public.cards
      join public.columns on columns.id = cards.column_id
      join public.boards on boards.id = columns.board_id
      where cards.id = attachments.card_id
      and public.is_workspace_member(boards.workspace_id)
      and public.get_user_role(boards.workspace_id) in ('owner', 'admin', 'member')
    )
  );

create policy "Uploaders and admins can delete attachments"
  on public.attachments for delete
  using (
    uploaded_by = auth.uid()
    or public.get_user_role(public.get_card_workspace_id(card_id)) in ('owner', 'admin')
  );

-- =====================================================
-- ACTIVITY LOG POLICIES
-- =====================================================

create policy "Members can view activity log"
  on public.activity_log for select
  using (public.is_workspace_member(workspace_id));

create policy "System can insert activity log"
  on public.activity_log for insert
  with check (true);

-- =====================================================
-- INVITATIONS POLICIES
-- =====================================================

create policy "Members can view workspace invitations"
  on public.invitations for select
  using (
    public.is_workspace_member(workspace_id)
    or email = (select email from auth.users where id = auth.uid())
  );

create policy "Admins can create invitations"
  on public.invitations for insert
  with check (
    public.get_user_role(workspace_id) in ('owner', 'admin')
  );

create policy "Admins can update invitations"
  on public.invitations for update
  using (
    public.get_user_role(workspace_id) in ('owner', 'admin')
  );

create policy "Admins can delete invitations"
  on public.invitations for delete
  using (
    public.get_user_role(workspace_id) in ('owner', 'admin')
  );

-- =====================================================
-- WEBHOOKS POLICIES
-- =====================================================

create policy "Admins can view webhooks"
  on public.webhooks for select
  using (
    public.get_user_role(workspace_id) in ('owner', 'admin')
  );

create policy "Admins can manage webhooks"
  on public.webhooks for all
  using (
    public.get_user_role(workspace_id) in ('owner', 'admin')
  );
