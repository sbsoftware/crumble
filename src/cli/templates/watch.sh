#!/usr/bin/env sh

SCRIPT_DIR=$(dirname "$0")

cd "$SCRIPT_DIR" || exit 1

exec "$SCRIPT_DIR/lib/crumble/src/watch.sh" "__CRUMBLE_NAME__" "__CRUMBLE_PORT__"
