FROM alpine:3.25@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc

# hadolint ignore=DL3018
RUN apk add --no-cache tinyproxy

COPY tinyproxy.conf /etc/tinyproxy/tinyproxy.conf
COPY entrypoint.sh /usr/local/bin/

# nobody in Alpine's base layout. hadolint DL3066 wants the numeric form.
USER 65534:65534

EXPOSE 8888

ENTRYPOINT ["entrypoint.sh"]
