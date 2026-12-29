-- Run only on the separate scratch database restored from an empty stack.
\set ON_ERROR_STOP on
begin;
do $$ begin
  if current_database() <> 'msmc_restore_check' or exists (select 1 from auth.users) then
    raise exception 'Requires the isolated empty rehearsal database';
  end if;
end $$;
create temp table inventory (entry jsonb);
\copy inventory from '/tmp/msmc-cms-inventory.csv' with (format csv, header true)
do $$ begin
  if (select count(distinct entry->>'id') from inventory) <> 29 then
    raise exception 'Unexpected inventory count';
  end if;
end $$;
-- Replace the synthetic rehearsal rows only. Keep the source export untouched.
delete from public.cms_entries;
insert into public.cms_entries
select (jsonb_populate_record(null::public.cms_entries, entry - 'created_by' - 'updated_by')).*
from inventory;
commit;
\i /tmp/msmc-drafts.sql
\i /tmp/msmc-drafts.sql
select collection,status,count(*) from public.cms_entries group by 1,2 order by 1,2;
set role anon;
select collection, count(*) from public.cms_entries group by 1;
reset role;
