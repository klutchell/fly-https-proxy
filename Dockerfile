FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

# hadolint ignore=DL3018
RUN apk add --no-cache tinyproxy

COPY tinyproxy.conf /etc/tinyproxy/tinyproxy.conf
COPY entrypoint.sh /usr/local/bin/

# nobody in Alpine's base layout. hadolint DL3066 wants the numeric form.
USER 65534:65534

EXPOSE 8888

ENTRYPOINT ["entrypoint.sh"]
