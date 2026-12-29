update public.cms_entries
set title = 'Mukiibi Bilali',
    payload = payload || '{"name":"Mukiibi Bilali","image":"/images/speaker.png"}'::jsonb
where collection = 'leadership' and slug = 'speaker';

update public.cms_entries
set slug = 'pro',
    title = 'Kato Emmanuel',
    payload = jsonb_build_object(
      'id', 'pro', 'slug', 'pro', 'office', 'Public Relations Officer',
      'name', 'Kato Emmanuel', 'role', 'PRO', 'mark', 'PRO',
      'description', 'Shares council news and responds to public enquiries.',
      'image', '/images/pro.png'
    )
where collection = 'leadership' and slug = 'heads-of-directorates';
