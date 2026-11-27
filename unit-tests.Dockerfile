FROM ghcr.io/tsukini22/ci:latest

RUN dnf install -y \
    # Unit tests building
    gtest-devel \
    gmock-devel \

    # Sanitizers (symbolized AddressSanitizer / LeakSanitizer reports)
    llvm \

    # Cleaning
    && dnf clean all
