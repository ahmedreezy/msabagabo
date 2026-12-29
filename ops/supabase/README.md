# Municipal Supabase migration

The main build targets the government server at https://makindyesmc.go.ug using the same-domain API routes. Netlify builds testing separately. Never commit credentials, exports or backup keys.

## Staged services

The root-owned installation is in `/opt/msmc-supabase`. The upstream Docker source is pinned to Supabase commit `9a003b4ac08434d9b2cdce9d024ebf3785f653ca`. Work from the stack directory. Keep the parent private and preserve the upstream read permissions on container initialization scripts. The generated .env must use `COMPOSE_FILE=docker-compose.yml:docker-compose.override.yml`. Check the resolved ports and avoid printing expanded secrets.

The gateway including Studio listens on loopback port 18000. Pooler ports 15432 and 16543 are local only. Use authenticated private access to Studio. Do not expose the gateway root. Public registration is disabled. The staged installation was initialized for the API subdomain. For the existing-domain option, set SUPABASE_PUBLIC_URL and SITE_URL to https://makindyesmc.go.ug and API_EXTERNAL_URL to https://makindyesmc.go.ug/auth/v1. Recreate affected services after updating the private .env.

## Automated backups

The daily job runs at 01:20 UTC (04:20 Kampala). In aaPanel Files, open `/www/backup/makindyesmc.go.ug/supabase/` to locate the encrypted Restic repository. Keep the directory root-owned with mode 0700 and outside every website root. Use Restic to manage snapshots. Deleting individual repository files can damage multiple backups.

The scheduled snapshot covers the self-hosted database named postgres, roles, configuration, uploads and functions. The rehearsal database is disposable. The cloud-cms and cloud-media tags are point-in-time exports only. Retention is 7 daily, 4 weekly and 3 monthly municipal snapshots. Health checks run every ten minutes and log failures to the system journal under msmc-health.

For a local integrity check run as root on the server.

```sh
export RESTIC_REPOSITORY=/www/backup/makindyesmc.go.ug/supabase
export RESTIC_PASSWORD_FILE=/opt/msmc-supabase/recovery.key
restic snapshots
restic check --read-data
```

Keep a separate protected copy of the recovery key in council custody. Off-server replication is deferred. Leave offsite.env absent. When a remote destination is approved, configure an initialized remote Restic repository through root-only `/opt/msmc-supabase/offsite.env` with RESTIC_REPOSITORY, a separate RESTIC_PASSWORD_FILE and provider settings. The same aaPanel server can run the copy job. For now, verify and restore the municipal tag locally. Local snapshots alone do not protect against server loss.

## Sender and assistant configuration

The cloud project uses the built-in Auth sender. The government stack uses no-reply@makindyesmc.go.ug on mail.makindyesmc.go.ug with STARTTLS on port 587. Keep SMTP credentials in the root-only stack .env. Check the SMTP certificate after each renewal and verify delivery to an authorized account. Recovery links return to /admin/login.

Keep OPENAI_API_KEY empty pending a council project key with access to the Responses API. The functions service reads OPENAI_API_KEY and OPENAI_CHAT_MODEL through the Compose override. Set them only in the private stack .env. After configuration, run `docker compose up -d auth functions` from the stack directory. Test an actual assistant response and a rejected unauthorized request without logging tokens or personal data.

## Cutover gates

For a fresh restore, omit old Auth sessions, refresh tokens and MFA session claims. Restore identities and user IDs. Upload media via Storage rather than copying object metadata alone. Apply 020_fix_release_validation.sql after 008_content_revisions.sql and test the isolated restore with psql -v ON_ERROR_STOP=1 -f ops/supabase/check-release.sql. The test rolls back its fixtures.

1. For the existing HTTPS domain, place same-domain.inc and proxy-headers.inc in /opt/msmc-supabase. Include same-domain.inc inside the existing HTTPS server block, check for route conflicts, then test Nginx before reload. Verify static files, REST, Auth, Storage, the assistant, and Vue fallback. Alternatively use api.nginx.conf only with a separate DNS record and certificate. Keep Studio private. Configure council SMTP and server-only assistant secrets. Verify Auth redirects, uploads, email delivery, and the assistant with production origins.
2. Use the [official database restore procedure](https://supabase.com/docs/guides/self-hosting/restore-from-platform) against a clean target. Export Cloud roles, schema, data, custom Auth triggers and Storage policies over a protected connection. Preserve IDs, accounts and both editor roles. Do not promote users without council approval. Transfer Storage objects separately and validate sizes and references. Take an encrypted local backup of the source first. Never use the rehearsal database as production.
3. Compare the restored schema and apply the missing 008_content_revisions.sql once. Never replay all numbered files against restored data. The remote collection check lacks achievements and FAQs. Generate reviewed draft SQL with `node ops/supabase/drafts.mjs` and apply to the restored target using psql with ON_ERROR_STOP. The script expands the allowed collection list and inserts missing drafts. Verify the department fallback and reviewed content before publishing any drafts. The rehearsal SQL is only for an isolated database with synthetic starter rows, with CSV and draft SQL at the specified temporary paths.
4. Freeze edits for the final sync, verify fresh counts, check JWT access, authenticated editing, publishing and rollback with authorized test accounts. Test anonymous REST access directly, since the homepage can display bundled content. Configure separate test credentials for Netlify and make sure it cannot write production data. Leave Cloud intact for at least 14 days and use sanitized test data only after a verified rollback window.
5. Set MSMC_PRODUCTION_URL to the chosen SUPABASE_PUBLIC_URL and MSMC_PRODUCTION_PUBLIC_KEY to the target's publishable key. Merge only after validation. Compare revision.txt with main, verify production requests, enable the live health check by creating the live marker in the installation root, and resume writes. On failure pause the deployment cron, restore the last verified static release and Cloud endpoint and reconcile any writes before reopening editing.
