# Docker Images

This repository contains Docker images for development and CI/CD.

> [!IMPORTANT]
> All exemple/explication are using `ci.Dockerfile`

## Repository Content

```
ghcr.io/tsukini22/git:latest # git/wget
ghcr.io/tsukini22/package:latest # git/wget with rpm/deb, windows installers + signature tools
ghcr.io/tsukini22/ci:latest # clang -> c/c++ with cmake & make
ghcr.io/tsukini22/unit-tests:latest # clang -> c/c++ unit-tests with cmake & make
ghcr.io/tsukini22/mingw64-ci:latest # mingw64 -> c/c++ windows cross compilation with cmake & make
ghcr.io/tsukini22/mingw64-unit-tests:latest # mingw64 -> c/c++ windows unit-tests run with wine
ghcr.io/tsukini22/ci-web:latest # ci + node/npm, perl, autotools, static libs, headless firefox
ghcr.io/tsukini22/mingw64-ci-web:latest # mingw64-ci + node/npm, perl, autotools
ghcr.io/tsukini22/global:latest # every tool of every image (ci-web + unit-tests + package + git + mingw64 + wine), all in one from fedora
ghcr.io/tsukini22/pruned:latest # from scratch: only nasm, ld, tcc, libasmatic and a static bash (no libc, no .so)
```

## Included tools

| Image | Tools |
| ----- | ----- |
| `git:latest` | `git`, `wget` |
| `package:latest` | `git`, `wget`, `rpm`, `createrepo-c`, `dpkg`, `gzip`, `xz`, `file`, `pacman (repo-add)`, `bsdtar`, `zstd`, `makensis (NSIS)`, `wixl (msitools)`, `zip`, `osslsigncode`, `mingw64-objdump` |
| `ci:latest` | `clang/clang++ (18)`, `ccache`, `cmake`, `make`, `nasm`, `rpm`, `git`, `pkg-config`, `python3`, `bsdtar`, `wget`, `libutils-pre (optimized, debug & asan)`, `libbrain-pre (optimized, debug & asan)`, `xstyle-pre`, `libasmatic-pre (optimized, debug & asan)`, `libasmatic-pruned-pre (without _start)` |
| `unit-tests:latest` | `ci:latest`, `Google test c++`, `llvm-symbolizer` (llvm) |
| `mingw64-ci:latest` | `mingw64-gcc/g++ (x86_64-w64-mingw32)`, `ccache`, `cmake`, `make`, `rpm`, `git`, `pkg-config`, `python3`, `wget`, `mingw64-binutils`, `mingw64-cmake`, `mingw64-pkg-config`, `mingw64-openssl`, `mingw64-winpthreads-static`, `mingw64-libutils-pre (optimized & debug)`, `mingw64-libbrain-pre (optimized & debug)`, `xstyle-pre` |
| `mingw64-unit-tests:latest` | `mingw64-ci:latest`, `Google test c++ (mingw64)`, `wine` |
| `ci-web:latest` | `ci:latest`, `node (LTS)`, `npm`, `npx`, `perl`, `autoconf`, `automake`, `libtool`, `m4`, `ninja`, `tar`, `xz`, `unzip`, `patch`, `glibc-static`, `libstdc++-static`, `firefox (headless, MOZ_HEADLESS=1)` |
| `mingw64-ci-web:latest` | `mingw64-ci:latest`, `node (LTS)`, `npm`, `npx`, `perl`, `autoconf`, `automake`, `libtool`, `m4`, `ninja`, `tar`, `xz`, `unzip`, `patch` |
| `global:latest` | `ci-web:latest` tools (`nasm` included), `Google test c++`, `llvm-symbolizer`, `createrepo-c`, `rpm-sign`, `dpkg`, `pacman (repo-add)`, `zstd`, `makensis (NSIS)`, `wixl (msitools)`, `zip`, `osslsigncode`, `file`, `mingw64-gcc/g++`, `mingw64-binutils`, `mingw64-cmake`, `mingw64-pkg-config`, `mingw64-openssl`, `mingw64-winpthreads-static`, `mingw64-libutils-pre`, `mingw64-libbrain-pre`, `libasmatic-pre`, `libasmatic-pruned-pre`, `Google test c++ (mingw64)`, `wine` (so `git`, `wget`, `ci`, `unit-tests`, `package`, `mingw64-ci` and `mingw64-unit-tests` tools) |
| `pruned:latest` | `nasm (3.02, static)`, `ld (2.46.1, static)`, `tcc (0.9.27, static)`, `libasmatic-pre (libasmatic.a, .inc, .h)`, `libasmatic-pruned-pre (libasmatic-pruned.a)`, `bash (5.3, static)` |

> [!NOTE]
> The `mingw64-*` images set `CC`, `CXX` and `CMAKE_TOOLCHAIN_FILE` (`/usr/share/mingw/toolchain-mingw64.cmake`):
> a plain `cmake -S . -B build` cross compiles for windows (x86_64). They are independent from the `ci`
> image (based on `fedora:44`). `mingw64-libutils-pre` installs the latest libutils (pre-release channel, may be unstable) for windows into the mingw sysroot
> (`find_package(utils)` works as is), `mingw64-libbrain-pre` does the same for brain, `xstyle-pre` is the native style checker (no linux `libutils`, no `clang`). `mingw64-unit-tests` sets `CMAKE_CROSSCOMPILING_EMULATOR=wine` so `ctest` runs the `.exe`.

> [!NOTE]
> `ci` and `mingw64-ci` install `libutils`, `brain` and `xstyle` from the [my-universe](https://tsukini22.github.io/my-universe) repositories
> (`install.sh --only libutils,brain,xstyle`), `ci` and `global` also `libasmatic` (rebuilt on `libasmatic-released`). libutils, brain and xstyle send `libutils-released`, `brain-released` and
> `xstyle-released` (`repository_dispatch`, secret `DOCKER_IMAGE_REPO_TOKEN`) after a package publication: both images are
> then rebuilt **without cache** (to install the new packages), then their `unit-tests` image.

> [!NOTE]
> `ci-web` is made for the web UI tests (node) and the superbuild of static C/C++ dependencies (OpenSSL, zlib, zstd, SQLite); it is derived
> from `ci` and rebuilt after it. `mingw64-ci-web` is its windows variant (derived from `mingw64-ci`, no firefox).
> `global` is built from `fedora:44` (not derived from any other image): it installs again every package of every other image, so keep it in
> sync with their Dockerfiles. It is rebuilt **without cache** after a libutils, brain, xstyle or libasmatic publication, like `ci` and `mingw64-ci`.
> The native `ci` toolchain stays the default (`CC=clang`), the windows one is not set globally: use `CC=$MINGW64_CC CXX=$MINGW64_CXX cmake -DCMAKE_TOOLCHAIN_FILE=$MINGW64_TOOLCHAIN_FILE ...` (`ctest` runs the `.exe` with `wine`
> through `CMAKE_CROSSCOMPILING_EMULATOR`).

> [!NOTE]
> `pruned` is built `FROM scratch`: every binary is static, there is no libc, no `.so` and no package manager. The `nasm` and `ld`
> binaries are the ones frozen in [libasmatic](https://github.com/TsukiNi22/libasmatic/tree/main/bin) (licenses in `/usr/share/licenses/`),
> `tcc -c` compiles C into `.o` for `ld` (`/usr/lib/tcc/libtcc1.a` for its helpers). Rebuilt without cache on `libasmatic-released`.
> `/usr/lib64/libasmatic-pruned.a` is the library without `_start`, for a program bringing its own.
> It cannot be a GitHub Actions `container:` (no `tail`, no node): run it with `docker run`.
>
> ```bash
> # -u _start: pulls the _start of libasmatic.a (ld only takes the members of an archive it needs)
> docker run --rm -v "$PWD:/workspace" ghcr.io/tsukini22/pruned:latest bash -c \
>     'nasm -f elf64 -I /usr/include/asmatic-asm/ main.asm && ld -u _start -o main main.o /usr/lib64/libasmatic.a && ./main'
> docker run --rm -v "$PWD:/workspace" ghcr.io/tsukini22/pruned:latest bash -c \
>     'tcc -c main.c && ld -u _start -o main main.o /usr/lib64/libasmatic.a /usr/lib/tcc/libtcc1.a && ./main'
> ```

## Status
| Name + Link | Version | Last Update | Status |
| ----------- | ------- | ----------- | ------ |
| [git][git-link] | ![Version][git-version] | ![Update][git-update] | ![Build Image - GIT][git-build] |
| [package][package-link] | ![Version][package-version] | ![Update][package-update] | ![Build Image - Package][package-build] |
| [ci][ci-link] | ![Version][ci-version] | ![Update][ci-update] | ![Build Image - CI][ci-build] |
| [unit-tests][unit-tests-link] | ![Version][unit-tests-version] | ![Update][unit-tests-update] | ![Build Image - Unit-Tests][unit-tests-build] |
| [mingw64-ci][mingw64-ci-link] | ![Version][mingw64-ci-version] | ![Update][mingw64-ci-update] | ![Build Image - MinGW64-CI][mingw64-ci-build] |
| [mingw64-unit-tests][mingw64-unit-tests-link] | ![Version][mingw64-unit-tests-version] | ![Update][mingw64-unit-tests-update] | ![Build Image - MinGW64-Unit-Tests][mingw64-unit-tests-build] |
| [ci-web][ci-web-link] | ![Version][ci-web-version] | ![Update][ci-web-update] | ![Build Image - CI-Web][ci-web-build] |
| [mingw64-ci-web][mingw64-ci-web-link] | ![Version][mingw64-ci-web-version] | ![Update][mingw64-ci-web-update] | ![Build Image - MinGW64-CI-Web][mingw64-ci-web-build] |
| [global][global-link] | ![Version][global-version] | ![Update][global-update] | ![Build Image - Global][global-build] |
| [pruned][pruned-link] | ![Version][pruned-version] | ![Update][pruned-update] | ![Build Image - Pruned][pruned-build] |

[git-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/git
[git-version]: https://ghcr-badge.egpl.dev/tsukini22/git/latest_tag?trim=major&label=latest
[git-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=git.Dockerfile
[git-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-git.yml/badge.svg

[package-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/package
[package-version]: https://ghcr-badge.egpl.dev/tsukini22/package/latest_tag?trim=major&label=latest
[package-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=package.Dockerfile
[package-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-package.yml/badge.svg

[ci-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/ci
[ci-version]: https://ghcr-badge.egpl.dev/tsukini22/ci/latest_tag?trim=major&label=latest
[ci-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=ci.Dockerfile
[ci-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-ci.yml/badge.svg

[unit-tests-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/unit-tests
[unit-tests-version]: https://ghcr-badge.egpl.dev/tsukini22/unit-tests/latest_tag?trim=major&label=latest
[unit-tests-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=unit-tests.Dockerfile
[unit-tests-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-unit-tests.yml/badge.svg

[mingw64-ci-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/mingw64-ci
[mingw64-ci-version]: https://ghcr-badge.egpl.dev/tsukini22/mingw64-ci/latest_tag?trim=major&label=latest
[mingw64-ci-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=mingw64-ci.Dockerfile
[mingw64-ci-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-mingw64-ci.yml/badge.svg

[mingw64-unit-tests-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/mingw64-unit-tests
[mingw64-unit-tests-version]: https://ghcr-badge.egpl.dev/tsukini22/mingw64-unit-tests/latest_tag?trim=major&label=latest
[mingw64-unit-tests-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=mingw64-unit-tests.Dockerfile
[mingw64-unit-tests-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-mingw64-unit-tests.yml/badge.svg

[ci-web-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/ci-web
[ci-web-version]: https://ghcr-badge.egpl.dev/tsukini22/ci-web/latest_tag?trim=major&label=latest
[ci-web-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=ci-web.Dockerfile
[ci-web-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-ci-web.yml/badge.svg

[mingw64-ci-web-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/mingw64-ci-web
[mingw64-ci-web-version]: https://ghcr-badge.egpl.dev/tsukini22/mingw64-ci-web/latest_tag?trim=major&label=latest
[mingw64-ci-web-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=mingw64-ci-web.Dockerfile
[mingw64-ci-web-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-mingw64-ci-web.yml/badge.svg

[global-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/global
[global-version]: https://ghcr-badge.egpl.dev/tsukini22/global/latest_tag?trim=major&label=latest
[global-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=global.Dockerfile
[global-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-global.yml/badge.svg

[pruned-link]: https://github.com/TsukiNi22/docker-image/pkgs/container/pruned
[pruned-version]: https://ghcr-badge.egpl.dev/tsukini22/pruned/latest_tag?trim=major&label=latest
[pruned-update]: https://img.shields.io/github/last-commit/TsukiNi22/docker-image?path=pruned.Dockerfile
[pruned-build]: https://github.com/TsukiNi22/docker-image/actions/workflows/build-image-pruned.yml/badge.svg


---

## Build locally

Clone the repository:

```bash
git clone https://github.com/TsukiNi22/docker-image.git
cd docker-image
```

Build the CI image:

```bash
docker build -t ci:latest -f ci.Dockerfile .
```

You can run it using:

```bash
docker run --rm -it ci:latest bash
```

## Publish to GitHub Container Registry (GHCR)

Tag the image:

```bash
docker tag ci:latest ghcr.io/<github_username_lowercase>/ci:latest
```

Authenticate with GitHub Container Registry:

```bash
echo <github_token> | docker login ghcr.io -u <github_username> --password-stdin
```

Push the image:

```bash
docker push ghcr.io/<github_username_lowercase>/ci:latest
```

## Use the pre-built image

Pull the latest image:

```bash
docker pull ghcr.io/tsukini22/ci:latest
```

Run a shell inside the container:

```bash
docker run --rm -it ghcr.io/tsukini22/ci:latest bash
```

## Use in GitHub Actions

```yaml
jobs:
  build:
    runs-on: ubuntu-latest

    container:
      image: ghcr.io/tsukini22/ci:latest

    steps:
      - uses: actions/checkout@v4

      - name: Configure
        run: cmake -B build -S .

      - name: Build
        run: cmake --build build
```

Windows cross compilation (same commands, the toolchain is set by the image):

```yaml
jobs:
  build-windows:
    runs-on: ubuntu-latest

    container:
      image: ghcr.io/tsukini22/mingw64-ci:latest

    steps:
      - uses: actions/checkout@v4

      - name: Configure
        run: cmake -B build -S . -DCMAKE_EXE_LINKER_FLAGS="-static"

      - name: Build
        run: cmake --build build
```

## Use in GitLab CI

```yaml
image: ghcr.io/tsukini22/ci:latest

stages:
  - build

build:
  stage: build
  script:
    - cmake -B build -S .
    - cmake --build build
```
