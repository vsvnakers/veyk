FROM veyk-f5:4.19.0
RUN apt-get -o Acquire::Retries=3 update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends yosys=0.33-5build2 && rm -rf /var/lib/apt/lists/*
