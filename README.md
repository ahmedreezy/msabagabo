# Vue 3 + Vite

This template should help get you started developing with Vue 3 in Vite. The template uses Vue 3 `<script setup>` SFCs, check out the [script setup docs](https://v3.vuejs.org/api/sfc-script-setup.html#sfc-script-setup) to learn more.

Learn more about IDE Support for Vue in the [Vue Docs Scaling up Guide](https://vuejs.org/guide/scaling-up/tooling.html#ide-support).

## Production deployment

GitHub Actions builds `main` and publishes only the compiled public files to `production-dist`. This generated branch includes `revision.txt` with the source commit. Never merge it into source branches. Before merging the self-hosting branch, follow the [Supabase cutover checklist](ops/supabase/README.md). Production builds on this branch require the public GitHub variables `MSMC_PRODUCTION_URL` and `MSMC_PRODUCTION_PUBLIC_KEY`.

To provision the government server, install a reviewed copy of `ops/deploy-municipal.sh` outside the web root. Run it as a dedicated deployment user with write access to `/www/wwwroot/makindyesmc.go.ug-vue` and read access to the public repository. After verifying the first release, point the aaPanel Nginx site root at `/www/wwwroot/makindyesmc.go.ug-vue/current` and retain the existing Vue fallback. Schedule the installed script every five minutes. Changes to the installed script require separate review and installation. Check `https://makindyesmc.go.ug/revision.txt` against the latest main SHA. For rollback, pause the schedule, switch the symlink to a verified earlier release and verify the site before resuming. Monitor disk usage and retain a previous working release.

Set the Netlify site's published branch to `testing`, disable branch deploys and previews, and keep the test Supabase settings in Netlify. The ignore command skips Git builds outside `testing`. Check which Supabase project is connected before editing CMS content. Website builds do not apply database migrations. Apply `supabase/migrations/019_leadership_portraits.sql` once the production portrait URLs return images.

## Municipal CMS

The protected CMS is available at `/admin`. It uses Supabase Authentication, Postgres, Row Level Security and Storage. Staff publish approved PDFs through **Public information → Notice board documents**; each record includes an official date, issuing department, category, reference number and public summary.

### Setup

1. Create a Supabase project.
2. In the Supabase dashboard, open **SQL Editor > New query**, paste all of `supabase/migrations/001_cms.sql`, and run it once.
3. Copy `.env.example` to `.env.local` and add the project URL and browser-safe publishable key from the Supabase **Connect** dialog. The legacy anonymous key remains supported as a fallback.
4. In **Authentication > Sign In / Providers**, keep Email enabled and disable public sign-ups so the CMS remains staff-only.
5. In **Authentication > Users**, create the first staff user with an email and password.
6. Promote that user to `admin` using the email-based create-or-promote SQL statement documented at the end of the migration. It also works when the Auth user was created before the migration.
7. Restart the development server, open `/admin`, and sign in.

Never place a Supabase secret key, `service_role` key, database password, or personal access token in a `VITE_` variable or commit it to Git. Every `VITE_` variable is bundled into the browser; this application only needs the publishable key.

## Mr. Ssabagabo AI service guide

The public website includes an AI municipal information guide. Its browser component calls the `mr-ssabagabo` Supabase Edge Function, which searches only published `service_guides`, `departments` and `publications` before requesting a grounded answer from the OpenAI Responses API.

### Deploy

1. Apply `supabase/migrations/006_mr_ssabagabo.sql` to the Supabase project.
2. Add the server-only Edge Function secrets:

   ```sh
   supabase secrets set OPENAI_API_KEY=... OPENAI_CHAT_MODEL=gpt-5.4-mini CHAT_ALLOWED_ORIGINS=https://your-domain.example CHAT_RATE_LIMIT_SALT=...
   ```

3. Deploy the function:

   ```sh
   supabase functions deploy mr-ssabagabo
   ```

4. In `/admin`, open **Departments & services > AI service guides**. Verify each process with the responsible office before publishing it.

If the browser reports `Failed to send a request to the Edge Function`, verify deployment with:

```sh
curl -i https://YOUR_PROJECT_REF.supabase.co/functions/v1/mr-ssabagabo
```

A `404` response with `Requested function was not found` means step 3 has not been completed for that Supabase project. The database migration and function deployment are both required.

The OpenAI API key and service-role key must remain server-side. The function sends only the visitor's question, a short conversation history and retrieved public excerpts. It sets `store: false` on every model request. Do not add private CMS collections to `search_public_assistant_knowledge`.

The migration includes one conservative education-enquiry guide. It does not claim unverified requirements, fees or processing times. Replace it with Client Charter guidance after municipal review.

Roles:

- `editor`: creates and updates drafts.
- `publisher`: publishes and deletes content.
- `admin`: publisher permissions plus staff-role management at the database level.

Use **Import starter content** once on an empty CMS to copy the current website content into drafts. Publishing an entry makes it available to the public website automatically; local source data remains the fallback if Supabase is unavailable.

### Departments and programmes

Department entries use one shared public structure: **mandate**, **sectors under the department**, then **frequently asked questions**. The CMS provides ordered repeatable editors for sectors and FAQs. Older entries that only contain `units` remain compatible; those units appear as sectors until staff save the richer structure. Department FAQs also feed the central `/faqs` page, so staff should maintain each answer in its department record rather than duplicate it.

Each department page also supports a dedicated Head of Department profile (verified name, title, portrait and welcome message), telephone, email, office location and public hours. Maintain these under **Departments & services → Departments**. Upload departmental documents once under **Public information → Notice board documents** and choose the matching **Show on department page** value; the document will then appear both on the central Municipal Notice Board and the departmental Notice Board.

The `projects` collection accepts both `Programme` and `Project` entries. Programme entries can include pillars, funding components, capital contracts and planned-versus-implemented activity records. The public canonical route is `/programmes-projects`; the older `/projects` route remains available for existing links.

Starter import creates missing records as drafts and never overwrites existing CMS work. On an established installation, import the missing Internal Audit, Planning Unit and GKMA records, then review existing department entries with the new sector and FAQ editors before publishing. Verify mandates, officer contacts, contract values, dates and reported progress with the responsible municipal office.

### Homepage imagery and delivery results

The homepage hero is managed in `/admin` under **Website presentation → Page heroes → home**. Staff can replace the image, write accessible image text and adjust horizontal or vertical focal points before publishing.

The **Ongoing activities & achievements** section is managed under **Homepage → Ongoing activities** for programme/project cards and their featured images, and **Homepage → Key achievements** for the numbered achievement ledger. Apply `supabase/migrations/007_homepage_achievements.sql` before publishing achievement records on an existing Supabase project.

### Metropolitan Development Forum

The confirmed MSMC Metropolitan Development Forum is published as an official PDF on the Municipal Notice Board and linked from the Community-Based Services department page. In `/admin`, upload replacement directories under **Public information → Notice board documents**, then paste the published document URL into **Departments → Community-Based Services → Public forums and committees**. Member names are maintained in the controlled PDF, not as a long webpage list. The same department editor manages the MDF FAQs, which automatically feed the central `/faqs` directory.

Apply `supabase/migrations/008_cbs_metropolitan_development_forum.sql` to enrich an existing Community-Based Services CMS record. The migration preserves the rest of the department payload, installs the confirmed 36-member directory and appends the two MDF FAQs only when they are missing.

Apply `supabase/migrations/012_municipal_notice_board.sql` after deploying the bundled PDF. It publishes the MDF directory in the CMS Notice Board and links the Community-Based Services record to the same download.

The Natural Resources and Physical Planning document packs are stored under `public/documents/natural-resources` and `public/documents/physical-planning`. The GKMA grievance committee source document is published as a branded PDF under `public/documents/works`. Apply `supabase/migrations/013_department_notice_board_documents.sql` after deploying these files to publish all 25 records in the CMS; each record is also routed to its owning department's Notice Board. Regenerate the grievance PDF with `npm run generate:grievance-pdf` while the supplied Word source remains at its configured local path.

The optimized portrait of Principal Engineer Wilber Mukasa is stored at `public/images/departments/wilber-mukasa-principal-engineer.webp`. Apply `supabase/migrations/014_works_principal_engineer_profile.sql` after deploying the image to update the live Works & Services department profile.

The optimized portrait of Principal Education Officer Nsangi Pauline is stored at `public/images/departments/nsangi-pauline-principal-education-officer.webp`. Apply `supabase/migrations/015_education_principal_officer_profile.sql` after deploying the image to update the live Education & Sports department profile.

The Physical Planning & Natural Resources leadership portraits are stored at `public/images/departments/matia-bisirikirwa-head-physical-planning.webp` and `public/images/departments/ssempala-alaphat-senior-environment-officer.webp`. Apply `supabase/migrations/016_physical_planning_environment_leadership.sql` after deploying the images to publish both technical profiles in the live CMS.

The Finance FY 2026/2027 budget and the Planning Unit list of proposed road names are bundled under `public/documents/finance` and `public/documents/planning`. Apply `supabase/migrations/017_finance_budget_and_proposed_road_names.sql` after deploying the PDFs so both records appear on the Municipal Notice Board and their respective department pages.

The complete e-Government Procurement FAQ collection is maintained in `src/data/eGpFaqs.js`. Apply `supabase/migrations/018_e_gp_procurement_faqs.sql` so all 43 questions appear in the central FAQ directory and under Procurement and Disposal on the Administration department page; the migration also removes the superseded Notice Board record if it existed in a preview deployment.
