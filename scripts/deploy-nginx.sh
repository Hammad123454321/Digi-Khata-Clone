#!/usr/bin/env bash
# Syncs the repo's nginx.conf to the VPS's active nginx site config and reloads nginx.
# Run this from the app directory on the VPS (e.g. as part of the deploy pipeline).
set -euo pipefail

SITE_NAME="${NGINX_SITE_NAME:-app.enshaalstore.com}"
DOMAIN="app.enshaalstore.com"
SITES_AVAILABLE="/etc/nginx/sites-available/${SITE_NAME}"
SITES_ENABLED="/etc/nginx/sites-enabled/${SITE_NAME}"
CERT_FILE="/etc/letsencrypt/live/${DOMAIN}/fullchain.pem"

# If the SSL certificate does not exist on the VPS yet, bootstrap HTTP first so nginx -t doesn't fail
if [ ! -f "${CERT_FILE}" ]; then
    echo "Notice: SSL certificate for ${DOMAIN} not found at ${CERT_FILE}."
    echo "Setting up bootstrap HTTP config for initial ACME / Certbot verification..."

    cat > "${SITES_AVAILABLE}" <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name ${DOMAIN};
    client_max_body_size 10m;

    location /api {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    location /admin {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    location /health {
        proxy_pass http://127.0.0.1:8000/health;
        access_log off;
    }

    location /metrics {
        proxy_pass http://127.0.0.1:8000/metrics;
        access_log off;
    }

    location / {
        proxy_pass http://127.0.0.1:8081;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

    ln -sf "${SITES_AVAILABLE}" "${SITES_ENABLED}"

    # Clean up obsolete site symlinks if they exist
    for old_site in enshaal.online web.enshaal.online; do
        if [ -L "/etc/nginx/sites-enabled/${old_site}" ]; then
            rm -f "/etc/nginx/sites-enabled/${old_site}"
        fi
    done

    nginx -t
    systemctl reload nginx

    # Try automatic certbot run if certbot is present
    if command -v certbot >/dev/null 2>&1; then
        echo "Running certbot to obtain SSL certificate for ${DOMAIN}..."
        certbot --nginx -d "${DOMAIN}" --non-interactive --agree-tos --register-unsafely-without-email || true
    fi

    # If certificate is now present, deploy production SSL config
    if [ -f "${CERT_FILE}" ]; then
        echo "SSL certificate found, deploying production SSL nginx configuration..."
        cp nginx.conf "${SITES_AVAILABLE}"
        nginx -t
        systemctl reload nginx
        echo "SSL successfully activated for ${DOMAIN}."
    else
        echo "Warning: Certbot has not created ${CERT_FILE} yet."
        echo "The HTTP service is active. Run this command manually on the VPS to finish SSL setup:"
        echo "    sudo certbot --nginx -d ${DOMAIN}"
    fi
else
    # SSL certificate already exists: deploy full production nginx.conf
    cp nginx.conf "${SITES_AVAILABLE}"
    ln -sf "${SITES_AVAILABLE}" "${SITES_ENABLED}"

    # Clean up obsolete site symlinks if they exist
    for old_site in enshaal.online web.enshaal.online; do
        if [ "${old_site}" != "${SITE_NAME}" ] && [ -L "/etc/nginx/sites-enabled/${old_site}" ]; then
            rm -f "/etc/nginx/sites-enabled/${old_site}"
        fi
    done

    nginx -t
    systemctl reload nginx
    echo "Nginx configuration updated and reloaded with SSL for ${DOMAIN}."
fi
