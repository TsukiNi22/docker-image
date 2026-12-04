FROM ghcr.io/tsukini22/ci:latest

RUN dnf install -y \
    # Node.js (LTS stream of fedora) with npm & npx (tests of the web UI)
    nodejs \
    nodejs-npm \

    # Perl (OpenSSL Configure script and its core modules)
    perl \
    perl-core \

    # Autotools (zlib / SQLite / libtool based dependencies built from the sources)
    autoconf \
    automake \
    libtool \
    m4 \
    ninja-build \

    # Sources archives & patches of the static dependencies superbuild
    tar \
    gzip \
    xz \
    unzip \
    patch \
    diffutils \

    # Static linking (OpenSSL, zlib, zstd, SQLite built as .a, executable linked with -static)
    glibc-static \
    libstdc++-static \

    # Headless Firefox (browser tests of the web UI)
    firefox \

    # Cleaning
    && dnf clean all

# Firefox never opens a window
ENV MOZ_HEADLESS=1

# pkg-config, make, cmake, ccache, clang... are inherited from the ci image
