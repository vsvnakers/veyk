FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    clang-18 cmake g++-13 ninja-build python3 \
    && rm -rf /var/lib/apt/lists/*
ENV CXX=clang++-18 VEYK_CC=clang-18 VEYK_CXX=clang++-18
WORKDIR /src
