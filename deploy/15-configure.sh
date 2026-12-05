#!/bin/sh
set -eu

# The backend is an HTTP(S) origin. Reject characters that could escape a JS string.
if ! printf '%s' "${API_BASE_URL:-}" | grep -Eq '^https?://[a-zA-Z0-9.-]+(:[0-9]+)?/?$' ||
   [ "$(printf '%s' "$API_BASE_URL" | wc -l)" -ne 0 ]; then
    printf '%s\n' 'Set API_BASE_URL to the HTTP(S) backend origin.' >&2
    exit 1
fi

printf 'globalThis.starkApiBaseUrl = "%s";\n' "$API_BASE_URL" \
    > /usr/share/nginx/html/app-config.js
