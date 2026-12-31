FROM veyk-v3:llvm18
RUN apt-get -o Acquire::Retries=3 update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends re2c libclang-18-dev z3 iverilog libzstd-dev libedit-dev zlib1g-dev libffi-dev && rm -rf /var/lib/apt/lists/*
# Ubuntu LLVM has EH disabled. Enable C++ exceptions for the standalone
# alive-tv target only. There is no in-process Alive2 plugin.
COPY alive.tar.gz /tmp/
RUN echo "276c39a050d3128ea155108f66ae8a9f8add4babc2041578fa32b30b1587f2b9  /tmp/alive.tar.gz" | sha256sum -c - && \
    mkdir /tmp/alive && cd /tmp/alive && tar xzf ../alive.tar.gz --strip-components=1 && \
    sed -i '/if (NOT LLVM_ENABLE_EH)/,/endif()/d; /find_package(Git REQUIRED)/d; s/COMMAND "${GIT_EXECUTABLE}" describe --tags --dirty --always/COMMAND "${CMAKE_COMMAND}" -E echo 25476953/' CMakeLists.txt && \
    cmake -B b -G Ninja -DLLVM_REQUIRES_EH=ON -DBUILD_LLVM_UTILS=ON -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_FLAGS="-Wno-error" && \
    cmake --build b --target alive-tv -j4 && cp b/alive-tv /usr/local/bin && \
    mkdir -p /usr/local/share/doc/alive2 && cp LICENSE* /usr/local/share/doc/alive2 && cd / && rm -rf /tmp/alive
