#!/bin/sh
# Starts Postiz, or a notice page when the service has too little memory for it.
log() { echo "[railway] $*"; }

# Memory: Postiz's web app, API and worker use about 1.6 GB at rest. At Railway's Trial limit
# (1 GB) the kernel kills the API and worker within seconds of every start, pm2 restarts them,
# and the health check never passes (96 kills in 10 minutes on a canary). Railway's "2 GB" is
# 2e9 bytes, so the floor sits just under it.
MIN_BYTES="${RAILWAY_MIN_MEMORY_BYTES:-1900000000}"
limit=$(cat /sys/fs/cgroup/memory.max 2>/dev/null || echo max)
case "$limit" in '' | max | *[!0-9]*) limit=0 ;; esac
if [ "$limit" -gt 0 ] && [ "$limit" -lt "$MIN_BYTES" ]; then
  title="Postiz needs more memory"
  body="This service is limited to $((limit / 1048576)) MB of memory, and Postiz uses about 1.6 GB at rest, so it would be killed and restarted over and over. Give the Postiz service at least 2 GB (move the workspace to the Hobby plan or higher, then Settings > Resources) and redeploy."
  log "$title: $body"
  log "showing a notice page on port ${PORT:-5000} until this is fixed"
  exec node /opt/railway-notice.mjs "$title" "$body"
fi

# Railway's PORT (5000) belongs to nginx; the backend also reads PORT, so give it 3000.
nginx && PORT=3000 exec pnpm run pm2
