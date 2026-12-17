# Every tool of the other images in one, built from fedora:44 (independent from the other images):
# git, package (rpm / deb / arch / windows installers & signatures), ci (clang, cmake, libutils, brain, xstyle, libasmatic),
# unit-tests (GTest, llvm), ci-web (node, perl, autotools, static libs, firefox), mingw64-ci (windows cross compilation),
# mingw64-ci-web, mingw64-unit-tests (GTest mingw64, wine).
# Keep it in sync by hand with the Dockerfiles of those images (their packages are listed again below).
FROM fedora:44

# Native toolchain (ci) by default
ENV CC=clang
ENV CXX=clang++

# Firefox never opens a window (ci-web)
ENV MOZ_HEADLESS=1

# Windows cross compilation (mingw64-ci), the toolchain is NOT set by default (the native ci tools stay the default):
# use `mingw64-cmake` or `cmake -DCMAKE_TOOLCHAIN_FILE=$MINGW64_TOOLCHAIN_FILE` (or CC / CXX below)
ENV MINGW64_TOOLCHAIN_FILE=/usr/share/mingw/toolchain-mingw64.cmake
ENV MINGW64_CC=x86_64-w64-mingw32-gcc
ENV MINGW64_CXX=x86_64-w64-mingw32-g++

# Windows tests executed through wine (mingw64-unit-tests, used by ctest only when cross compiling)
ENV CMAKE_CROSSCOMPILING_EMULATOR=wine
ENV WINEDEBUG=-all
ENV WINEPATH=/usr/x86_64-w64-mingw32/sys-root/mingw/bin
# No mono / gecko install prompt (no display in the CI)
ENV WINEDLLOVERRIDES="mscoree,mshtml=;winemenubuilder.exe=d"

# git, package & ci images
RUN dnf install -y \
    # HTTPS certificats
    ca-certificates \

    # Scripts
    wget \
    curl \
    which \
    procps-ng \

    # Compilation
    ccache \
    cmake \
    make \
    nasm \
    rpm-build \
    git \

    # Compilation package
    pkgconf-pkg-config \
    python3 \
    bsdtar \

    # Compilation Common Dependencies
    openssl-devel \

    # Signature (needed by rpm-build)
    gnupg2 \

    # clang
    clang \

    # Signature & repo RPM
    createrepo_c \
    rpm-sign \

    # Signature & repo DEB
    dpkg \
    dpkg-dev \
    apt-utils \
    gzip \
    xz \
    file \

    # Signature & repo Arch (repo-add, pacman-key)
    pacman \
    zstd \

    # Windows installers (.exe NSIS / .msi) & archives
    mingw32-nsis \
    msitools \
    zip \

    # Windows signature (Authenticode)
    osslsigncode \

    # Cleaning
    && dnf clean all

# unit-tests & ci-web images
RUN dnf install -y \
    # Unit tests building
    gtest-devel \
    gmock-devel \

    # Sanitizers (symbolized AddressSanitizer / LeakSanitizer reports)
    llvm \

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

# mingw64-ci, mingw64-ci-web & mingw64-unit-tests images
RUN dnf install -y \
    # Windows cross compilation (x86_64-w64-mingw32) + dll dependencies inspection (x86_64-w64-mingw32-objdump)
    mingw64-gcc \
    mingw64-gcc-c++ \
    mingw64-binutils \

    # CMake toolchain & pkg-config wrappers (mingw64-cmake, x86_64-w64-mingw32-pkg-config)
    mingw64-filesystem \

    # Static runtime (standalone .exe without the gcc/pthread dll)
    mingw64-winpthreads-static \

    # Compilation Common Dependencies (windows)
    mingw64-openssl \

    # Run the windows executables (ctest emulator)
    wine-core \

    # Unit tests building (no mingw64 package: built from the sources)
    # CC / CXX (clang by default) are used by the mingw toolchain file when defined: the mingw compilers are given here
    && git clone -q --depth 1 https://github.com/google/googletest.git /tmp/googletest \
    && CC=$MINGW64_CC CXX=$MINGW64_CXX cmake -S /tmp/googletest -B /tmp/googletest-build -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_TOOLCHAIN_FILE=$MINGW64_TOOLCHAIN_FILE \
        -DCMAKE_INSTALL_PREFIX=/usr/x86_64-w64-mingw32/sys-root/mingw \
    && cmake --build /tmp/googletest-build --parallel \
    && cmake --install /tmp/googletest-build \
    && rm -rf /tmp/googletest /tmp/googletest-build \

    # Wine prefix created at build time (the first start takes ~5 min)
    && wine wineboot --init \
    && wineserver --kill \

    # Cleaning
    && dnf clean all

# my-universe packages (ci & mingw64-ci images)
RUN wget -qO- https://tsukini22.github.io/my-universe/install.sh | bash -s -- --no-sudo --only libutils,brain,xstyle,libasmatic \

    # libutils & brain pre-release channel (latest version, even unstable), linux (optimized, debug & asan) & windows
    # (optimized & debug, mingw sysroot), xstyle pre-release channel (coding style checker / fixer, + its completion),
    # libasmatic pre-release channel (x86-64 NASM library without libc: .a, .inc, .h; optimized, debug & asan, with _start
    # and without it: -pruned)
    && dnf install -y \
        libutils-pre libutils-db-pre libutils-as-pre \
        libbrain-pre libbrain-db-pre libbrain-as-pre \
        mingw64-libutils-pre mingw64-libutils-db-pre \
        mingw64-libbrain-pre mingw64-libbrain-db-pre \
        xstyle-pre \
        libasmatic-pre libasmatic-db-pre libasmatic-as-pre \
        libasmatic-pruned-pre libasmatic-db-pruned-pre libasmatic-as-pruned-pre \

    # Cleaning
    && dnf clean all

WORKDIR /workspace
