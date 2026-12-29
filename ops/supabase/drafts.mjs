// Emit SQL on stdout for the private target only, after restoring cloud data.
import * as site from '../../src/data/siteData.js'
const collections = {
  departments: site.departments, achievements: site.homepageAchievements,
  projects: site.projects, publications: site.publications, stats: site.homepageStats,
  leadership: site.leadership, page_presentations: site.pagePresentations,
  updates: site.updates, environment: site.environmentBulletins, faqs: site.officialFaqs,
}
const entries = Object.entries(collections).flatMap(([collection, rows]) =>
  rows.map((row, sort_order) => {
    const payload = structuredClone(row)
    if (payload.contentRelease === 'product-owner-2026') payload.reviewStatus = 'needs-review'
    const title = payload.title || payload.name || payload.label || payload.office ||
      payload.question || (payload.date && `Daily environment · ${payload.date}`)
    if (!title) throw new Error(`Missing title for ${collection} #${sort_order}`)
    return { collection, title, slug: payload.slug || null, sort_order, payload }
  }))
const data = JSON.stringify(entries).replaceAll("'", "''")
console.log(`begin;
set local standard_conforming_strings = on;
lock table public.cms_entries in share row exclusive mode;
alter table public.cms_entries drop constraint if exists cms_entries_collection_check;
alter table public.cms_entries add constraint cms_entries_collection_check
check (collection in ('updates','projects','publications','departments','stats',
'environment','leadership','page_presentations','service_guides','achievements','faqs'));
insert into public.cms_entries(collection, title, slug, sort_order, payload, status)
select d.collection,d.title,d.slug,d.sort_order,d.payload,'draft'
from jsonb_to_recordset('${data}'::jsonb)
as d(collection text,title text,slug text,sort_order int,payload jsonb)
where not exists (
  select 1 from public.cms_entries e where e.collection=d.collection
  and (e.slug=d.slug or lower(trim(e.title))=lower(trim(d.title))
       or (d.collection='environment' and e.payload->>'date'=d.payload->>'date'))
) on conflict do nothing;
commit;`)
