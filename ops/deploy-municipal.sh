#!/usr/bin/env bash
# Install outside the web root. Run as the site deployment user.
set -euo pipefail
umask 022
base=/www/wwwroot/makindyesmc.go.ug-vue
repo=https://github.com/dape-technologies/msabagabo.git
cd "$base"
exec 9>.deploy.lock
flock -n 9 || exit 0
export GIT_TERMINAL_PROMPT=0
if [[ ! -d static.git ]]; then
  git init --quiet --bare static.git
fi
git --git-dir=static.git fetch -q --no-tags --depth=1 "$repo" refs/heads/production-dist
release=$(git --git-dir=static.git rev-parse FETCH_HEAD)
revision=$(git --git-dir=static.git show "$release:revision.txt")
[[ $revision =~ ^[a-f0-9]{40}$ ]]
target="releases/$release"
if [[ -L current && $(readlink current) == "$target" ]]; then exit 0; fi
[[ ! -e current || -L current ]] || exit 1
[[ $(git ls-remote "$repo" refs/heads/main | cut -f1) == "$revision" ]] || exit 0

# Only extract ordinary static files. Never run code from the build on the server.
git -c core.quotepath=false --git-dir=static.git ls-tree -r "$release" | awk '
  $1 != "100644" || $0 !~ /\.(html|css|js|txt|woff2|png|jpg|jpeg|webp|svg|pdf|docx|ico)$/ {bad=1}
  END {exit bad}'
mkdir -p releases
if [[ ! -e "$target" ]]; then
  stage=$(mktemp -d releases/.incoming.XXXXXXXX)
  git --git-dir=static.git archive "$release" | tar -x -C "$stage"
  chmod 755 "$stage"
  test -s "$stage/index.html"
  test -d "$stage/assets"
  mv -T "$stage" "$target"
fi
test "$(cat "$target/revision.txt")" = "$revision"
test -s "$target/index.html"
ln -s "$target" ".current-$$"
mv -Tf ".current-$$" current
echo "Activated $revision"
