#!/usr/bin/env bash
# Root-only job on the municipal host. No credentials in source control.
set -euo pipefail
umask 077
cd /opt/msmc-supabase
exec 9>backup.lock
flock -n 9 || exit 1
export RESTIC_REPOSITORY=/opt/msmc-supabase/repository
export RESTIC_PASSWORD_FILE=/opt/msmc-supabase/recovery.key
mkdir -p exports
trap 'rm -f /opt/msmc-supabase/exports/database.dump /opt/msmc-supabase/exports/roles.sql' EXIT
cd stack
docker compose exec -T db pg_dump -U supabase_admin -Fc postgres > ../exports/database.dump
docker compose exec -T db pg_restore --list < ../exports/database.dump >/dev/null
docker compose exec -T db pg_dumpall -U supabase_admin --roles-only --no-role-passwords > ../exports/roles.sql
cd ..
restic backup --quiet --tag municipal exports stack/.env stack/docker-compose*.yml stack/volumes/storage stack/volumes/functions
restic forget --tag municipal --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune --quiet
if [[ -f offsite.env ]]; then
  source offsite.env
  : "${RESTIC_REPOSITORY:?}" "${RESTIC_PASSWORD_FILE:?}"
  [[ $RESTIC_REPOSITORY != /opt/msmc-supabase/repository ]]
  restic copy --from-repo /opt/msmc-supabase/repository --from-password-file /opt/msmc-supabase/recovery.key --tag municipal --quiet
  restic forget --tag municipal --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune --quiet
fi
date -u +%FT%TZ > last-success
