# syntax=docker/dockerfile:1
# Only what assembles, compiles and links a libasmatic program, FROM scratch (no libc, no .so, no package manager):
# nasm + ld (static, frozen in libasmatic/bin/), tcc (static C compiler: .c -> .o for ld), libasmatic (.a, .inc, .h,
# with _start and without it: -pruned, pre-release channel) and a static bash to chain the commands. Every binary is
# static: there is no dynamic loader.
# The builder stage below is thrown away, only /out is copied into the image.

# =========================
# Versions
# =========================
# branch of libasmatic holding bin/nasm and bin/ld: always the latest (no version pinned, like the packages)
ARG LIBASMATIC_REF=main
# "-pre": latest build, may be unstable (like libutils in ci) / "": stable
ARG LIBASMATIC_CHANNEL=-pre
ARG BASH_SRC_VERSION=5.3
ARG BASH_SHA256=0d5cd86965f869a26cf64f4b71be7b96f90a3ba8b3d74e27e8e9d9d5550f31ba
ARG TCC_VERSION=0.9.27
ARG TCC_SHA256=de23af78fca90ce32dff2dd45b3432b2334740bb9bb7b05bf60fdbfc396ceb9c

# =========================
# Builder (fedora, thrown away)
# =========================
FROM fedora:44 AS builder

ARG LIBASMATIC_REF
ARG LIBASMATIC_CHANNEL
ARG BASH_SRC_VERSION
ARG BASH_SHA256
ARG TCC_VERSION
ARG TCC_SHA256

RUN dnf install -y \
    # Downloads (wget for the my-universe install.sh, like the other images)
    ca-certificates \
    curl \
    wget \
    git \
    tar \
    gzip \
    bzip2 \

    # Static builds of bash and tcc
    gcc \
    make \
    glibc-static \

    # Cleaning
    && dnf clean all

# Downloads: each mirror tried in turn, with retries (ftp.gnu.org alone timed out on the runner), the sha256 decides
ENV CURL_RETRY="--retry 5 --retry-all-errors --retry-delay 5 --connect-timeout 30"

# bash, linked statically (the only shell of the image: /bin/bash, /bin/sh)
RUN for mirror in https://ftpmirror.gnu.org/gnu https://mirrors.kernel.org/gnu https://ftp.gnu.org/gnu; do \
        curl -fsSLO ${CURL_RETRY} ${mirror}/bash/bash-${BASH_SRC_VERSION}.tar.gz && break; \
    done \
    && echo "${BASH_SHA256}  bash-${BASH_SRC_VERSION}.tar.gz" | sha256sum -c - \
    && tar xf bash-${BASH_SRC_VERSION}.tar.gz \
    && cd bash-${BASH_SRC_VERSION} \
    && ./configure --enable-static-link --without-bash-malloc --disable-nls CFLAGS=-O2 > /dev/null \
    && make -j"$(nproc)" > /dev/null \
    && strip bash \
    && install -D -m 755 bash /out/bin/bash \
    && ln -s bash /out/bin/sh \
    && install -D -m 644 COPYING /out/usr/share/licenses/bash/COPYING

# tcc, linked statically: tcc -c main.c gives main.o (no assembler, no linker needed by tcc itself)
# no bound checking (tcc -b): its bcheck.c uses __malloc_hook, removed from glibc 2.34
RUN for mirror in https://download.savannah.gnu.org/releases https://download-mirror.savannah.gnu.org/releases; do \
        curl -fsSLO ${CURL_RETRY} ${mirror}/tinycc/tcc-${TCC_VERSION}.tar.bz2 && break; \
    done \
    && echo "${TCC_SHA256}  tcc-${TCC_VERSION}.tar.bz2" | sha256sum -c - \
    && tar xf tcc-${TCC_VERSION}.tar.bz2 \
    && cd tcc-${TCC_VERSION} \
    && ./configure --prefix=/usr --tccdir=/usr/lib/tcc --extra-cflags="-O2 -fcommon" --extra-ldflags=-static > /dev/null \
    && make -j"$(nproc)" tcc libtcc1.a BCHECK_O= > /dev/null \
    && strip tcc \
    && install -D -m 755 tcc /out/usr/bin/tcc \
    && install -D -m 644 libtcc1.a /out/usr/lib/tcc/libtcc1.a \
    && mkdir -p /out/usr/lib/tcc/include \
    && cp include/*.h /out/usr/lib/tcc/include/ \
    && install -D -m 644 COPYING /out/usr/share/licenses/tcc/COPYING

# stdint.h of a freestanding C (tcc has none, asmatic.h includes it), x86-64 LP64
COPY <<'EOF' /out/usr/lib/tcc/include/stdint.h
#ifndef _STDINT_H
    #define _STDINT_H

typedef signed char int8_t;
typedef short int16_t;
typedef int int32_t;
typedef long int64_t;
typedef unsigned char uint8_t;
typedef unsigned short uint16_t;
typedef unsigned int uint32_t;
typedef unsigned long uint64_t;
typedef long intptr_t;
typedef unsigned long uintptr_t;
typedef long intmax_t;
typedef unsigned long uintmax_t;

    #define INT8_MIN (-128)
    #define INT16_MIN (-32767 - 1)
    #define INT32_MIN (-2147483647 - 1)
    #define INT64_MIN (-9223372036854775807L - 1)
    #define INT8_MAX 127
    #define INT16_MAX 32767
    #define INT32_MAX 2147483647
    #define INT64_MAX 9223372036854775807L
    #define UINT8_MAX 255
    #define UINT16_MAX 65535
    #define UINT32_MAX 4294967295U
    #define UINT64_MAX 18446744073709551615UL
    #define INTPTR_MIN INT64_MIN
    #define INTPTR_MAX INT64_MAX
    #define UINTPTR_MAX UINT64_MAX
    #define SIZE_MAX UINT64_MAX

#endif
EOF

# nasm & ld: the static binaries frozen in libasmatic (versions, sources and licenses in its bin/README.md)
RUN git clone -q --depth 1 --branch ${LIBASMATIC_REF} https://github.com/TsukiNi22/libasmatic.git /src/libasmatic \
    && install -D -m 755 /src/libasmatic/bin/nasm /out/usr/bin/nasm \
    && install -D -m 755 /src/libasmatic/bin/ld /out/usr/bin/ld \
    && mkdir -p /out/usr/share/licenses/nasm-ld \
    && cp /src/libasmatic/bin/README.md /src/libasmatic/bin/licenses/* /out/usr/share/licenses/nasm-ld/

# libasmatic from the my-universe repositories: only the optimized .a (with _start, and without it: -pruned), the NASM
# .inc and the C headers are kept
RUN wget -qO- https://tsukini22.github.io/my-universe/install.sh | bash -s -- --no-sudo --only libasmatic \
    && dnf install -y libasmatic${LIBASMATIC_CHANNEL} libasmatic-pruned${LIBASMATIC_CHANNEL} \
    && install -D -m 644 /usr/lib64/libasmatic.a /out/usr/lib64/libasmatic.a \
    && install -D -m 644 /usr/lib64/libasmatic-pruned.a /out/usr/lib64/libasmatic-pruned.a \
    && mkdir -p /out/usr/include /out/usr/share/licenses/libasmatic \
    && cp -r /usr/include/asmatic-asm /usr/include/asmatic /usr/include/asmatic.h /out/usr/include/ \
    && cp /src/libasmatic/LICENSE /out/usr/share/licenses/libasmatic/LICENSE \
    && dnf clean all

# Empty folders of the image: /tmp (bash here-documents), /workspace (the project)
RUN mkdir -p -m 1777 /out/tmp \
    && mkdir -p /out/workspace

# =========================
# Image (scratch)
# =========================
FROM scratch

COPY --from=builder /out/ /

ENV PATH=/usr/bin:/bin

WORKDIR /workspace

CMD ["/bin/bash"]
