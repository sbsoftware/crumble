#!/usr/bin/env sh

SCRIPT_DIR=$(dirname "$0")

cd "$SCRIPT_DIR" || exit 1

# Read the host-side choice without exporting project settings to the container.
# Application configuration is loaded separately in the environment where it runs.
WATCH_POLL=$(if [ -f .env ]; then . ./.env > /dev/null; fi; printf '%s' "${CRUMBLE_WATCH_POLL:-auto}")

# Bind mounts need polling on Docker Desktop, but Linux can use filesystem events.
case "$WATCH_POLL" in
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
