FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09
RUN apt-get -o Acquire::Retries=3 update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends python3 && rm -rf /var/lib/apt/lists/*
COPY xls.tar.gz /tmp/
RUN echo "9c7901ddea04114d5e858e3fde5a8f687fd5a5833244670a60ed56947cda31b2  /tmp/xls.tar.gz" | sha256sum -c - && \
    mkdir /opt/xls && tar xzf /tmp/xls.tar.gz --strip-components=1 -C /opt/xls && rm /tmp/xls.tar.gz
ENV PATH=/opt/xls:$PATH
