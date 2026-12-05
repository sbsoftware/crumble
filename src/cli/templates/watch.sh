#!/usr/bin/env sh

SCRIPT_DIR=$(dirname "$0")

if [ -f "$SCRIPT_DIR/.env" ]; then
  # Export sourced assignments so the delegated watcher inherits them.
  set -a
  . "$SCRIPT_DIR/.env"
  set +a
fi

cd "$SCRIPT_DIR" || exit 1

# Bind mounts need polling on Docker Desktop, but Linux can use filesystem events.
case "${CRUMBLE_WATCH_POLL:-auto}" in
  1) set -- --poll ;;
  0) set -- ;;
  *)
    case "$(uname -s)" in
      Darwin|MINGW*|MSYS*|CYGWIN*|Windows*) set -- --poll ;;
      *) set -- ;;
    esac
    ;;
esac
exec "$SCRIPT_DIR/lib/crumble/src/watch.sh" "__CRUMBLE_NAME__" "__CRUMBLE_PORT__" "$@"
