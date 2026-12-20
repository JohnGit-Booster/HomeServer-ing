#!/usr/bin/env bash
# Look after the Docker apps (Pi-hole, Immich, Nextcloud).
#   bash apps.sh                   -> which apps are running
#   bash apps.sh update            -> download new versions of all apps and restart them
#   bash apps.sh update immich     -> only one app
#   bash apps.sh restart nextcloud -> restart one app
#   bash apps.sh stop immich       -> stop one app    (start: bash apps.sh start immich)
#   bash apps.sh logs pihole       -> last log lines of one app
# Apps live in /DATA/AppData/<name>/docker-compose.yml
set -uo pipefail
ROOT=/DATA/AppData
D=docker
docker info >/dev/null 2>&1 || D="sudo docker"

apps() { for f in "$ROOT"/*/docker-compose.yml; do [ -f "$f" ] && basename "$(dirname "$f")"; done; }
compose() { (cd "$ROOT/$1" && $D compose "${@:2}"); }

CMD="${1:-status}"
NAME="${2:-}"
if [ -n "$NAME" ] && [ ! -f "$ROOT/$NAME/docker-compose.yml" ]; then
  echo "No app called '$NAME'. Apps: $(apps | xargs)"; exit 1
fi
TARGETS="${NAME:-$(apps)}"

case "$CMD" in
  status)
    for a in $TARGETS; do echo "== $a"; compose "$a" ps --format '   {{.Name}}  {{.Status}}'; done
    echo; df -h /DATA | awk 'NR==2 {print "Free space: "$4" of "$2}'
    ;;
  update)
    for a in $TARGETS; do
      echo "== Updating $a"
      [ "$a" = immich ] && echo "   (Big Immich updates sometimes need extra steps: https://github.com/immich-app/immich/releases)"
      compose "$a" pull && compose "$a" up -d
    done
    $D image prune -f >/dev/null
    ;;
  restart|stop|start)
    [ -n "$NAME" ] || { echo "Which app? e.g.  bash apps.sh $CMD immich"; exit 1; }
    case "$CMD" in
      restart) compose "$NAME" restart ;;
      stop)    compose "$NAME" stop ;;
      start)   compose "$NAME" up -d ;;
    esac
    ;;
  logs)
    [ -n "$NAME" ] || { echo "Which app? e.g.  bash apps.sh logs immich"; exit 1; }
    compose "$NAME" logs --tail 50
    ;;
  *) sed -n '2,9p' "$0" ;;
esac
