FROM veyk-graph:46
COPY lean/ /opt/lean/
RUN lean --version && cadical --version
