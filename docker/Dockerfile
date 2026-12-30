FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09 AS v1
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    clang-18 cmake g++-13 ninja-build python3 \
    && rm -rf /var/lib/apt/lists/*
ENV CXX=clang++-18 VEYK_CC=clang-18 VEYK_CXX=clang++-18
WORKDIR /src

# Keep the V0 host layer reusable. RV64 tests run on a virtual bare-metal board.
RUN apt-get -o Acquire::Retries=5 update \
    && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
       lld-18 qemu-system-misc gcc-riscv64-unknown-elf \
    && rm -rf /var/lib/apt/lists/*
ENV VEYK_LD=ld.lld-18 VEYK_RV64_CC=clang-18 VEYK_RV64_CXX=clang++-18

FROM v1 AS v2
RUN apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=180 update \
    && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=180 install -y --no-install-recommends \
       llvm-18-dev llvm-18-tools \
    && rm -rf /var/lib/apt/lists/*
ENV LLVM_DIR=/usr/lib/llvm-18/lib/cmake/llvm

FROM v2 AS v3
RUN apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=180 update \
    && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
       libclang-rt-18-dev \
    && rm -rf /var/lib/apt/lists/*
ENV CC=clang-18
# Upstream sources are pinned and kept in the image for offline engineering tests.
ADD --checksum=sha256:ea170e73e447703e8359308ca2e4366a3ae0c4304a8665896f068c736781c651 https://www.sqlite.org/2024/sqlite-amalgamation-3450300.zip /opt/veyk/sqlite.zip
ADD --checksum=sha256:d368f9c39a33a3aef800f5be372ec1df1c12ad57ada1f60adc62f24c0e348469 https://codeload.github.com/fmtlib/fmt/zip/refs/tags/10.2.1 /opt/veyk/fmt.zip
RUN chmod 644 /opt/veyk/*.zip
