# ifx from Intel's apt repository.
# PKG is an apt package spec, e.g. intel-oneapi-compiler-fortran-2026.2=2026.2.1-990
FROM ubuntu:22.04
ARG PKG
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
 && curl -fsSL https://apt.repos.intel.com/intel-gpg-keys/GPG-PUB-KEY-INTEL-SW-PRODUCTS.PUB \
    | gpg --dearmor -o /usr/share/keyrings/oneapi.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/oneapi.gpg] https://apt.repos.intel.com/oneapi all main" \
    > /etc/apt/sources.list.d/oneapi.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends "$PKG" binutils gcc g++ libc6-dev \
 && rm -rf /var/lib/apt/lists/*
# setvars.sh puts the compiler and its runtime on PATH and LD_LIBRARY_PATH
RUN printf '#!/bin/bash\nsource /opt/intel/oneapi/setvars.sh >/dev/null\nexec "$@"\n' > /usr/local/bin/oneapi \
 && chmod +x /usr/local/bin/oneapi
ENTRYPOINT ["/usr/local/bin/oneapi"]
