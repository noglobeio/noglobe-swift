#!/bin/bash
# version.sh VERSION [PATH...]: is this commit a new version? The newest tag is the last one.
#   higher than the last one            publish=true
#   the same, nothing in PATH changed   publish=false
#   the same although PATH changed, or lower: an error
set -euo pipefail
new=$1; shift
[[ $new =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "::error::'$new' is not a version such as 1.2.3"; exit 1; }
last=$(git tag --list 'v[0-9]*' --sort=-v:refname | head -n 1); last=${last#v}
publish=true
if [ "$new" = "$last" ]; then
  publish=false
  changed=; [ $# = 0 ] || changed=$(git diff --name-only "v$last" HEAD -- "$@")
  if [ -n "$changed" ]; then
    echo "::error::Version $last is published already, but these files changed. Raise the version:"
    echo "$changed"; exit 1
  fi
elif [ -n "$last" ] && [ "$(printf '%s\n' "$last" "$new" | sort -V | tail -n 1)" != "$new" ]; then
  echo "::error::Version $new is lower than the last one, $last"; exit 1
fi
echo "last: ${last:-none}, now: $new, publish: $publish"
printf 'version=%s\npublish=%s\n' "$new" "$publish" >> "${GITHUB_OUTPUT:-/dev/null}"
