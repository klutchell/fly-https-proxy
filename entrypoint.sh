#!/bin/sh
set -eu

CONF="/tmp/tinyproxy.conf"

# The proxy is public, so it never runs without BasicAuth.
: "${PROXY_USER:?must be set, refusing to start an open proxy}"
: "${PROXY_PASS:?must be set, refusing to start an open proxy}"

# tinyproxy splits config lines on whitespace and has no quoting, so a space,
# quote or newline would break the BasicAuth line or add a directive.
case "${PROXY_USER}${PROXY_PASS}" in
    *[!A-Za-z0-9._~-]*)
        echo "PROXY_USER and PROXY_PASS may only contain A-Z a-z 0-9 . _ ~ -" >&2
        exit 1
        ;;
esac

cat /etc/tinyproxy/tinyproxy.conf > "$CONF"

echo "LogLevel ${LOG_LEVEL:-Connect}" >> "$CONF"
echo "BasicAuth ${PROXY_USER} ${PROXY_PASS}" >> "$CONF"

if [ -n "${ALLOWED_IPS:-}" ]; then
    echo "$ALLOWED_IPS" | tr ',' '\n' | while read -r ip; do
        ip=$(echo "$ip" | tr -d '[:space:]')
        [ -n "$ip" ] && echo "Allow ${ip}" >> "$CONF"
    done
else
    echo "Allow 0.0.0.0/0" >> "$CONF"
fi

exec tinyproxy -d -c "$CONF"
