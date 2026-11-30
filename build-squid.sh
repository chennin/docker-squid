#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
sed -e "s/Types: deb/Types: deb deb-src/" -i /etc/apt/sources.list.d/debian.sources && \
apt-get update && \
apt-get -y --no-install-recommends install ca-certificates wget libtool-bin gpg dirmngr gpg-agent && \
apt-get -y build-dep squid-openssl

export CXXFLAGS="-O2 -s -march=x86-64-v3 -mtune=generic -pipe -fhardened -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer -fstrict-flex-arrays=3 -fno-delete-null-pointer-checks -fno-strict-overflow -fno-strict-aliasing -fzero-call-used-regs=used-gpr -flto=auto -ffat-lto-objects -Wformat -Werror=format-security -Wno-error=deprecated-declarations -Wtrampolines -Wl,-Bsymbolic-functions -Wl,--as-needed -Wl,--no-copy-dt-needed-entries -Wl,-z,nodlopen -Wl,-z,noexecstack -Wl,-z,relro -Wl,-z,now"
export CFLAGS="$CXXFLAGS"
export CPPFLAGS="-Wdate-time"

# https://github.com/squid-cache/squid/releases/download/SQUID_7_6/squid-7.6.tar.xz
pkgver=$(echo "${VER_TAG}" | sed -e 's/SQUID_//' -e 's/_/./')
wget -q "https://github.com/squid-cache/squid/releases/download/${VER_TAG}/squid-$pkgver.tar.xz" && \
wget -q "https://github.com/squid-cache/squid/releases/download/${VER_TAG}/squid-$pkgver.tar.xz.asc" && \
wget -q "https://www.squid-cache.org/pgp.asc" && \
gpg --import pgp.asc && \
gpg --verify "squid-$pkgver.tar.xz.asc" "squid-$pkgver.tar.xz" && echo "✓ Verified" || exit 1
mkdir squid && tar --strip-components=1 -C squid -xf "squid-$pkgver.tar.xz" && \
cd squid && \
./configure \
     --prefix=/opt/squid \
     --enable-auth \
     --enable-auth-basic \
     --enable-auth-ntlm \
     --enable-auth-digest \
     --enable-auth-negotiate \
     --enable-removal-policies="lru,heap" \
     --enable-storeio="aufs,ufs,diskd,rock" \
     --enable-delay-pools \
     --enable-arp-acl \
     --with-openssl \
     --enable-snmp \
     --enable-linux-netfilter \
     --enable-ident-lookups \
     --enable-useragent-log \
     --enable-cache-digests \
     --enable-referer-log \
     --enable-arp-acl \
     --enable-htcp \
     --enable-carp \
     --enable-epoll \
     --with-large-files \
     --enable-arp-acl \
     --with-default-user=proxy \
     --enable-async-io \
     --enable-truncate \
     --enable-icap-client \
     --enable-ssl-crtd \
     --disable-arch-native \
     --disable-strict-error-checking \
     --enable-wccpv2
make -j"$(nproc)" && \
make install && \
mkdir -p /runtime-libs && \
ldd "/opt/squid/sbin/squid" | grep -o '/[^ ]*' | grep -v local \
       | sort -u > /tmp/libs.txt \
    && test -s /tmp/libs.txt \
    && xargs -a /tmp/libs.txt cp --parents -L -t /runtime-libs/ \
    && find /runtime-libs -type f | sort
