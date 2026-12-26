#!/bin/bash
# latest.sh VERSION TRIES 'COMMAND'...: every command must print VERSION, which is what
# people get who ask for the latest one. Registries need a while: a try each minute.
set -uo pipefail
version=$1 tries=$2; shift 2
get() { curl -fsSL -A noglobe-ci --max-time 20 "$1"; }
for try in $(seq "$tries"); do
  wrong=0
  for command; do
    now=$(eval "$command" 2> /dev/null); now=${now#v}
    [ "$now" = "$version" ] || { wrong=1; echo "try $try: '${now:-nothing}' instead of $version from: $command"; }
  done
  [ $wrong = 0 ] && { echo "latest is $version everywhere"; exit 0; }
  [ "$try" = "$tries" ] || sleep 60
done
echo "::error::The latest version is not $version everywhere"; exit 1
