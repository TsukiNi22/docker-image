FROM ghcr.io/tsukini22/mingw64-ci:latest

RUN dnf install -y \
    # Node.js (LTS stream of fedora) with npm & npx (web UI bundled in the windows build)
    nodejs \
    nodejs-npm \

    # Perl (OpenSSL Configure script and its core modules)
    perl \
    perl-core \

    # Autotools (zlib / SQLite / libtool based dependencies cross compiled from the sources)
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

    # Cleaning
    && dnf clean all

# make, cmake, ccache, pkg-config, mingw64-gcc/g++, CC/CXX and CMAKE_TOOLCHAIN_FILE are inherited from the mingw64-ci image
