FROM debian:trixie-slim AS build
ENV VER_TAG=SQUID_7_8
WORKDIR /
SHELL ["/bin/bash", "-c", "-o", "pipefail"]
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

RUN mkdir -p /runtime-libs && \
    for file in /opt/squid/sbin/squid $(find /opt/squid/libexec/ -type f -executable \! -name "*.sh"); do \
      ldd "$file" 2>/dev/null | grep -o '/[^ ]*' | grep -v local; \
    done | sort -u > /tmp/libs.txt \
    && test -s /tmp/libs.txt \
    && xargs -a /tmp/libs.txt cp --parents -L -t /runtime-libs/ \
    && find /runtime-libs -type f | sort

FROM scratch
COPY --from=build /opt/squid /opt/squid
COPY --from=build /etc/passwd /etc/passwd
COPY --from=build /etc/group /etc/group
COPY --from=build /runtime-libs/ /
# proxy = 13
COPY --from=build --chown=13:13 /var/tmp/run /var/run

USER 13
CMD ["/opt/squid/sbin/squid", "-N", "-Y", "-C"]
