-- Validate all release members before bulk publication. Rollback only needs an entry ID.
create or replace function public.rollback_cms_entry(supplied_entry_id uuid)
returns public.cms_entries
language plpgsql
security definer
set search_path = public
as $$
declare
  archived_revision public.cms_entry_revisions;
  current_entry public.cms_entries;
  restored_entry public.cms_entries;
begin
  if not public.cms_has_role(array['publisher', 'admin']) then
    raise exception 'Publisher permission is required.';
  end if;

  select * into current_entry from public.cms_entries where id = supplied_entry_id for update;
  select * into archived_revision from public.cms_entry_revisions
  where entry_id = supplied_entry_id and review_status = 'archived'
  order by updated_at desc limit 1 for update;
  if archived_revision.id is null then raise exception 'No previous published version is available.'; end if;

  insert into public.cms_entry_revisions (entry_id, title, slug, payload, sort_order, review_status, release_key, created_by, reviewed_by)
  values (current_entry.id, current_entry.title, current_entry.slug, current_entry.payload, current_entry.sort_order, 'archived', current_entry.payload ->> 'contentRelease', current_entry.updated_by, auth.uid());

  update public.cms_entries
  set title = archived_revision.title, slug = archived_revision.slug, payload = archived_revision.payload,
      sort_order = archived_revision.sort_order, status = 'published', published_at = now(), updated_by = auth.uid()
  where id = supplied_entry_id returning * into restored_entry;
  delete from public.cms_entry_revisions where id = archived_revision.id;
  return restored_entry;
end;
$$;

create or replace function public.publish_cms_release(supplied_release_key text)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  revision record;
  published_count integer := 0;
  draft_count integer := 0;
begin
  if not public.cms_has_role(array['publisher', 'admin']) then
    raise exception 'Publisher permission is required.';
  end if;

  if exists (
    select 1
    from public.cms_entry_revisions as candidate
    where candidate.release_key = supplied_release_key
      and candidate.review_status in ('draft', 'in_review')
  ) or exists (
    select 1
    from public.cms_entries as entry
    where entry.status = 'draft'
      and entry.payload ->> 'contentRelease' = supplied_release_key
      and coalesce(entry.payload ->> 'reviewStatus', '') <> 'approved'
  ) then
    raise exception 'Every active record in the release must be approved before bulk publication.';
  end if;

  if exists (
    select 1
    from public.cms_entry_revisions as candidate
    join public.cms_entries as entry on entry.id = candidate.entry_id
    where candidate.release_key = supplied_release_key
      and candidate.review_status = 'approved'
      and not public.cms_owner_payload_is_publishable(entry.collection, candidate.payload)
  ) or exists (
    select 1
    from public.cms_entries as entry
    where entry.status = 'draft'
      and entry.payload ->> 'contentRelease' = supplied_release_key
      and entry.payload ->> 'reviewStatus' = 'approved'
      and not public.cms_owner_payload_is_publishable(entry.collection, entry.payload)
  ) then
    raise exception 'The release contains incomplete owner-content records.';
  end if;

  for revision in
    select * from public.cms_entry_revisions
    where release_key = supplied_release_key and review_status = 'approved'
    order by created_at
  loop
    perform public.publish_cms_revision(revision.id);
    published_count := published_count + 1;
  end loop;

  update public.cms_entries
  set status = 'published', published_at = now(), updated_by = auth.uid()
  where status = 'draft'
    and payload ->> 'contentRelease' = supplied_release_key
    and payload ->> 'reviewStatus' = 'approved';
  get diagnostics draft_count = row_count;
  published_count := published_count + draft_count;
  return published_count;
end;
$$;
