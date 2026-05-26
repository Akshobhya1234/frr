FROM ubuntu:24.04 AS build

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential autoconf automake libtool pkg-config \
    python3 python3-dev bison flex gawk git ca-certificates cmake \
    libjson-c-dev libreadline-dev libpcre2-dev libcap-dev libc-ares-dev \
    protobuf-c-compiler libprotobuf-c-dev libelf-dev \
    && rm -rf /var/lib/apt/lists/*

COPY libyang-2.1.148.tar.gz /tmp/libyang-2.1.148.tar.gz

RUN tar -xf /tmp/libyang-2.1.148.tar.gz -C /tmp
RUN cmake -S /tmp/libyang-2.1.148 -B /tmp/libyang-build \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_BUILD_TYPE=Release \
    -DENABLE_BUILD_TESTS=OFF
RUN cmake --build /tmp/libyang-build -j"$(nproc)"
RUN cmake --install /tmp/libyang-build
RUN DESTDIR=/tmp/libyang-root cmake --install /tmp/libyang-build
RUN ldconfig

WORKDIR /src/frr
COPY src/ /src/frr/

RUN ./bootstrap.sh
RUN ./configure \
    --prefix=/usr \
    --bindir=/usr/bin \
    --sbindir=/usr/lib/frr \
    --sysconfdir=/etc \
    --localstatedir=/var \
    --disable-doc

RUN make -j"$(nproc)"
RUN make DESTDIR=/tmp/frr-root install

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    libjson-c5 libreadline8t64 libpcre2-8-0 libcap2 libc-ares2 \
    libprotobuf-c1 libelf1t64 \
    telnet iproute2 iputils-ping tshark tcpdump procps net-tools vim-tiny \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -r -g 92 frr && \
    groupadd -r -g 93 frrvty && \
    useradd -r -u 92 -g 92 -M -d /var/run/frr -s /usr/sbin/nologin -c "FRR FRRouting suite" frr && \
    usermod -a -G frrvty frr

COPY --from=build /tmp/libyang-root/ /
COPY --from=build /tmp/frr-root/ /
COPY frr.conf /etc/frr/frr.conf
COPY crypto-routes-smoke.conf /usr/share/frr/crypto-routes-smoke.conf

RUN mkdir -p /etc/frr /var/run/frr /var/log/frr /var/lib/frr /usr/share/frr && \
    chown -R frr:frr /etc/frr /var/run/frr /var/log/frr /var/lib/frr && \
    chmod 775 /etc/frr /var/run/frr /var/log/frr /var/lib/frr && \
    touch /etc/frr/vtysh.conf && \
    chown frr:frrvty /etc/frr/vtysh.conf && \
    chmod 640 /etc/frr/vtysh.conf && \
    printf 'zebra=yes\nbgpd=yes\nospfd=yes\nisisd=yes\nstaticd=yes\nvtysh_enable=yes\n' > /etc/frr/daemons && \
    chown frr:frr /etc/frr/daemons && \
    chmod 640 /etc/frr/daemons && \
    ldconfig

EXPOSE 179 2601 2604 2605 2608

CMD ["/usr/lib/frr/watchfrr", "zebra", "bgpd", "ospfd", "isisd", "staticd"]
