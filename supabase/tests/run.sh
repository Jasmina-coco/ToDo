#!/bin/sh
# Runs schema.sql and the rule checks on a throwaway local Postgres. Usage: supabase/tests/run.sh
set -e
export LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
here=$(cd "$(dirname "$0")" && pwd)
dir=$(mktemp -d /tmp/pgt.XXXX)  # short path: the socket name has a length limit
initdb -D "$dir" -U postgres --no-locale -E UTF8 >/dev/null
pg_ctl -D "$dir" -o "-p 54329 -k $dir -c listen_addresses=''" -l "$dir/log" start >/dev/null
trap 'pg_ctl -D "$dir" stop >/dev/null; rm -rf "$dir"' EXIT
psql() { command psql -h "$dir" -p 54329 -U postgres -d postgres -v ON_ERROR_STOP=1 -q "$@"; }
psql -f "$here/stub_auth.sql"
psql -f "$here/../schema.sql"
psql -f "$here/../schema.sql"   # must be safe to run twice
psql -f "$here/sync_rules.sql"
