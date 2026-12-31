#!/usr/bin/env bash
set -euo pipefail
cid=$(docker run -d --platform "$2" --network none -e PUID=1234 -e PGID=1234 "$1")
trap 'docker rm -fv "$cid" >/dev/null' EXIT
docker exec "$cid" ffmpeg -version >/dev/null
docker exec "$cid" node --input-type=module -e '
  import { setTimeout as delay } from "node:timers/promises"
  import assert from "node:assert/strict"
  assert.equal(process.env.VERSION, "main")
  for (let i = 0; i < 90; i++) {
    const res = await fetch("http://127.0.0.1:8484/api/is-auth-active", {
      signal: AbortSignal.timeout(3000)
    }).catch(() => null)
    if (res) {
      assert.equal(res.status, 200)
      assert.equal(typeof (await res.json()).isAuthActive, "boolean")
      process.exit(0)
    }
    await delay(1000)
  }
  throw new Error("Production API did not start")
'
