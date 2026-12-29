-- Run with psql -v ON_ERROR_STOP=1 on an isolated restore.
begin;
do $$
declare
  actor uuid := gen_random_uuid();
  item uuid := gen_random_uuid();
  batch text := gen_random_uuid()::text;
begin
  insert into auth.users(id, email) values (actor, actor::text || '@example.invalid');
  update public.profiles set role = 'publisher' where id = actor;
  perform set_config('request.jwt.claim.sub', actor::text, true);
  insert into public.cms_entries(id, title, collection, status)
  values (item, 'Before', 'updates', 'published');
  insert into public.cms_entry_revisions(entry_id, title, release_key, review_status)
  values (item, 'After', batch, 'draft');
  begin
    perform public.publish_cms_release(batch);
    raise exception 'Draft was accepted';
  exception when raise_exception then
    if sqlerrm <> 'Every active record in the release must be approved before bulk publication.' then
      raise;
    end if;
  end;
  update public.cms_entry_revisions set review_status = 'approved' where entry_id = item;
  if public.publish_cms_release(batch) <> 1 then
    raise exception 'Release count mismatch';
  end if;
  if (select title from public.cms_entries where id = item) <> 'After' then
    raise exception 'Publication failed';
  end if;
  if (public.rollback_cms_entry(item)).title <> 'Before' then
    raise exception 'Rollback failed';
  end if;
end;
$$;
rollback;
