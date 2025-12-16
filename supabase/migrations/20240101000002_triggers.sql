-- Migration: Triggers and Functions
-- Version: 20240101000002
-- Description: Automated triggers for updated_at timestamps and activity logging

-- =====================================================
-- UPDATED_AT TRIGGER FUNCTION
-- =====================================================

create or replace function public.update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

comment on function public.update_updated_at_column is 'Auto-update updated_at timestamp';

-- Apply to relevant tables
create trigger update_workspaces_updated_at 
  before update on public.workspaces
  for each row execute function public.update_updated_at_column();

create trigger update_boards_updated_at 
  before update on public.boards
  for each row execute function public.update_updated_at_column();

create trigger update_columns_updated_at 
  before update on public.columns
  for each row execute function public.update_updated_at_column();

create trigger update_cards_updated_at 
  before update on public.cards
  for each row execute function public.update_updated_at_column();

create trigger update_comments_updated_at 
  before update on public.comments
  for each row execute function public.update_updated_at_column();

create trigger update_webhooks_updated_at 
  before update on public.webhooks
  for each row execute function public.update_updated_at_column();

-- =====================================================
-- ACTIVITY LOG TRIGGERS
-- =====================================================

-- Log card activities
create or replace function public.log_card_activity()
returns trigger as $$
declare
  workspace_id_val uuid;
  board_id_val uuid;
begin
  -- Get workspace_id and board_id for this card
  select boards.workspace_id, boards.id into workspace_id_val, board_id_val
  from public.columns
  join public.boards on boards.id = columns.board_id
  where columns.id = coalesce(new.column_id, old.column_id);
  
  if TG_OP = 'INSERT' then
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      new.id,
      auth.uid(),
      'card_created',
      jsonb_build_object('title', new.title, 'column_id', new.column_id)
    );
  elsif TG_OP = 'UPDATE' then
    -- Card moved to different column
    if old.column_id != new.column_id then
      insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
      values (
        workspace_id_val,
        board_id_val,
        new.id,
        auth.uid(),
        'card_moved',
        jsonb_build_object(
          'title', new.title,
          'from_column', old.column_id,
          'to_column', new.column_id
        )
      );
    -- Card archived/restored
    elsif old.archived != new.archived then
      insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
      values (
        workspace_id_val,
        board_id_val,
        new.id,
        auth.uid(),
        case when new.archived then 'card_archived' else 'card_restored' end,
        jsonb_build_object('title', new.title)
      );
    -- General card update
    else
      insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
      values (
        workspace_id_val,
        board_id_val,
        new.id,
        auth.uid(),
        'card_updated',
        jsonb_build_object(
          'title', new.title,
          'changes', jsonb_build_object(
            'title_changed', old.title != new.title,
            'description_changed', old.description != new.description,
            'priority_changed', old.priority != new.priority,
            'due_date_changed', old.due_date != new.due_date
          )
        )
      );
    end if;
  end if;
  
  return coalesce(new, old);
end;
$$ language plpgsql security definer;

create trigger log_card_changes
  after insert or update on public.cards
  for each row execute function public.log_card_activity();

-- Log comment activities
create or replace function public.log_comment_activity()
returns trigger as $$
declare
  workspace_id_val uuid;
  board_id_val uuid;
begin
  select boards.workspace_id, boards.id into workspace_id_val, board_id_val
  from public.cards
  join public.columns on columns.id = cards.column_id
  join public.boards on boards.id = columns.board_id
  where cards.id = coalesce(new.card_id, old.card_id);
  
  if TG_OP = 'INSERT' then
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      new.card_id,
      auth.uid(),
      'comment_created',
      jsonb_build_object('comment_id', new.id, 'has_mentions', array_length(new.mentions, 1) > 0)
    );
  elsif TG_OP = 'UPDATE' then
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      new.card_id,
      auth.uid(),
      'comment_updated',
      jsonb_build_object('comment_id', new.id)
    );
  elsif TG_OP = 'DELETE' then
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      old.card_id,
      auth.uid(),
      'comment_deleted',
      jsonb_build_object('comment_id', old.id)
    );
  end if;
  
  return coalesce(new, old);
end;
$$ language plpgsql security definer;

create trigger log_comment_changes
  after insert or update or delete on public.comments
  for each row execute function public.log_comment_activity();

-- Log label changes
create or replace function public.log_label_activity()
returns trigger as $$
declare
  workspace_id_val uuid;
  board_id_val uuid;
  label_name text;
begin
  select boards.workspace_id, boards.id into workspace_id_val, board_id_val
  from public.cards
  join public.columns on columns.id = cards.column_id
  join public.boards on boards.id = columns.board_id
  where cards.id = coalesce(new.card_id, old.card_id);
  
  if TG_OP = 'INSERT' then
    select name into label_name from public.labels where id = new.label_id;
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      new.card_id,
      auth.uid(),
      'label_added',
      jsonb_build_object('label_id', new.label_id, 'label_name', label_name)
    );
  elsif TG_OP = 'DELETE' then
    select name into label_name from public.labels where id = old.label_id;
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      old.card_id,
      auth.uid(),
      'label_removed',
      jsonb_build_object('label_id', old.label_id, 'label_name', label_name)
    );
  end if;
  
  return coalesce(new, old);
end;
$$ language plpgsql security definer;

create trigger log_label_changes
  after insert or delete on public.card_labels
  for each row execute function public.log_label_activity();

-- Log assignee changes
create or replace function public.log_assignee_activity()
returns trigger as $$
declare
  workspace_id_val uuid;
  board_id_val uuid;
begin
  select boards.workspace_id, boards.id into workspace_id_val, board_id_val
  from public.cards
  join public.columns on columns.id = cards.column_id
  join public.boards on boards.id = columns.board_id
  where cards.id = coalesce(new.card_id, old.card_id);
  
  if TG_OP = 'INSERT' then
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      new.card_id,
      auth.uid(),
      'assignee_added',
      jsonb_build_object('assigned_user_id', new.user_id)
    );
  elsif TG_OP = 'DELETE' then
    insert into public.activity_log (workspace_id, board_id, card_id, user_id, activity_type, metadata)
    values (
      workspace_id_val,
      board_id_val,
      old.card_id,
      auth.uid(),
      'assignee_removed',
      jsonb_build_object('removed_user_id', old.user_id)
    );
  end if;
  
  return coalesce(new, old);
end;
$$ language plpgsql security definer;

create trigger log_assignee_changes
  after insert or delete on public.card_assignees
  for each row execute function public.log_assignee_activity();

-- =====================================================
-- AUTO-OWNER ON WORKSPACE CREATION
-- =====================================================

-- Automatically make workspace creator the owner
create or replace function public.add_workspace_owner()
returns trigger as $$
begin
  insert into public.workspace_members (workspace_id, user_id, role)
  values (new.id, auth.uid(), 'owner');
  return new;
end;
$$ language plpgsql security definer;

create trigger add_workspace_owner_trigger
  after insert on public.workspaces
  for each row execute function public.add_workspace_owner();

-- =====================================================
-- AUTO-UPDATE CHECKLIST ITEM COMPLETION 
-- =====================================================

create or replace function public.update_checklist_item_completion()
returns trigger as $$
begin
  if new.completed and old.completed = false then
    new.completed_at = now();
    new.completed_by = auth.uid();
  elsif not new.completed and old.completed = true then
    new.completed_at = null;
    new.completed_by = null;
  end if;
  return new;
end;
$$ language plpgsql;

create trigger update_checklist_item_completion_trigger
  before update on public.checklist_items
  for each row execute function public.update_checklist_item_completion();
