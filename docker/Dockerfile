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
