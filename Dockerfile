FROM debian:trixie-slim AS build
ENV VER_TAG=SQUID_7_8
COPY build-squid.sh .
RUN ./build-squid.sh
RUN mkdir -p /var/tmp/run && chmod --reference=/var/run /var/tmp/run && \
  cat <<EOF >>/opt/squid/etc/squid.conf
logfile_rotate 0
cache_log stdio:/dev/tty
access_log stdio:/dev/tty
cache_store_log stdio:/dev/tty
pid_filename /var/run/squid.pid
EOF

FROM scratch
COPY --from=build /opt/squid /opt/squid
COPY --from=build /etc/passwd /etc/passwd
COPY --from=build /etc/group /etc/group
COPY --from=build /runtime-libs/ /
COPY --from=build --chown=proxy:proxy /var/tmp/run /var/run

USER proxy
CMD ["/opt/squid/sbin/squid", "-N", "-Y", "-C"]
