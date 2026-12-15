FROM alpine:3.21@sha256:bc21487101ae47172509130ee1092cc273a831968d64b617776d1f69c81e42ab

# hadolint ignore=DL3018
RUN apk add --no-cache tinyproxy

COPY tinyproxy.conf /etc/tinyproxy/tinyproxy.conf
COPY entrypoint.sh /usr/local/bin/

# nobody in Alpine's base layout. hadolint DL3066 wants the numeric form.
USER 65534:65534

EXPOSE 8888

ENTRYPOINT ["entrypoint.sh"]
