#!/usr/bin/env bash
# Syncs the repo's nginx.conf to the VPS's active nginx site config and reloads nginx.
# Run this from the app directory on the VPS (e.g. as part of the deploy pipeline).
set -euo pipefail

SITE_NAME="${NGINX_SITE_NAME:-enshaal.online}"
SITES_AVAILABLE="/etc/nginx/sites-available/${SITE_NAME}"

cp nginx.conf "${SITES_AVAILABLE}"

nginx -t
systemctl reload nginx
