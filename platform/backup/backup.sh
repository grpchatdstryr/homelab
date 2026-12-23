#!/bin/sh
# Backs up and restores app data with restic. Runs inside the cluster.
#
#   backup.sh nightly              every app, then remove old backups
#   backup.sh backup APP           one app
#   backup.sh restore APP [ID]     put one app's data back (default: the newest backup)
#   backup.sh list [APP]           show the backups
#
# Each app is stopped while its files are copied, so a database is never copied half written.
set -eu

# ./homelab passes its command this way; the nightly job uses plain arguments.
# shellcheck disable=SC2086
[ -z "${BACKUP_COMMAND:-}" ] || set -- $BACKUP_COMMAND

kubectl=/kubectl/bin/kubectl
restic="restic --retry-lock 15m"
host="--host homelab"

# Prints "namespace folder" for each data folder of an app.
folders() {
  $kubectl get pvc -A -l "homelab/backup=true,homelab/app=$1" --no-headers \
    -o custom-columns=N:.metadata.namespace,P:.metadata.name
}

# Remembers how many copies ran, so that an app you switched off yourself stays off.
stop_app() {
  app=$1
  ns=$(folders "$app" | awk 'NR==1 {print $1}')
  [ -n "$ns" ] || { echo "no data to back up for '$app'"; return 1; }
  replicas=$($kubectl -n "$ns" get deploy "$app" -o jsonpath='{.spec.replicas}')
  stopped="$ns/$app/$replicas"
  $kubectl -n "$ns" scale deploy "$app" --replicas=0
  $kubectl -n "$ns" wait --for=delete pod -l "homelab/app=$app" --timeout=10m
}

start_app() {
  [ -n "${stopped:-}" ] || return 0
  ns=${stopped%%/*}; rest=${stopped#*/}
  $kubectl -n "$ns" scale deploy "${rest%/*}" --replicas="${rest#*/}"
  stopped=""
}
stopped=""
trap start_app EXIT        # whatever goes wrong, the app is started again
trap 'exit 1' INT TERM

paths() { folders "$1" | while read -r ns pvc; do echo "/data/$ns/$pvc"; done; }

backup_app() {
  echo "== $1"
  stop_app "$1" || return 1
  code=0
  # shellcheck disable=SC2046,SC2086
  $restic backup $host --tag "$1" $(paths "$1") || code=$?
  start_app
  return $code
}

$restic cat config >/dev/null 2>&1 || $restic init

case "${1:-}" in
  nightly)
    failed=""
    for app in $($kubectl get pvc -A -l homelab/backup=true --no-headers \
        -o custom-columns=A:.metadata.labels.homelab/app | sort -u); do
      backup_app "$app" || failed="$failed $app"
    done
    # shellcheck disable=SC2086
    $restic forget $host --group-by host,tags --keep-last 5 --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
    $restic check
    [ -z "$failed" ] || { echo "FAILED:$failed"; exit 1; }
    ;;
  backup)
    backup_app "$2"
    ;;
  restore)
    stop_app "$2"
    include=""
    for p in $(paths "$2"); do include="$include --include $p"; done
    # shellcheck disable=SC2086
    $restic restore "${3:-latest}" $host --tag "$2" --target / $include --delete
    ;;
  list)
    # shellcheck disable=SC2086
    $restic snapshots $host ${2:+--tag "$2"}
    ;;
  *) sed -n '2,8p' "$0"; exit 2 ;;
esac
