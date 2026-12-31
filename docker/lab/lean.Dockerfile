FROM veyk-lab:llvm18
COPY lean/ /opt/lean/
ENV PATH=/opt/lean/bin:$PATH
RUN lean --version
