#!/usr/bin/env bash
set -euo pipefail

# The web deployment intentionally uses the supplied Yenebet v128 bundle.
# Its source remains in yenebet-web so Vercel publishes the exact static UI.
rm -rf build/web
mkdir -p build/web
cp -R yenebet-web/. build/web/

# A v128-compatible API can be enabled per Vercel environment without
# modifying the supplied source bundle. Empty keeps its intended demo mode.
if [[ -n "${YENEBET_API_BASE:-}" ]]; then
  YENEBET_API_BASE="$YENEBET_API_BASE" node -e '
    const fs = require("fs");
    const file = "build/web/js/config.js";
    const source = fs.readFileSync(file, "utf8");
    const apiBase = JSON.stringify(process.env.YENEBET_API_BASE.replace(/\/$/, ""));
    if (!/apiBase:\s*\x27\x27/.test(source)) throw new Error("Expected v128 apiBase setting was not found.");
    fs.writeFileSync(file, source.replace(/apiBase:\s*\x27\x27/, `apiBase: ${apiBase}`));
  '
fi
