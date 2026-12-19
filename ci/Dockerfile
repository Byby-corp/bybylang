FROM ubuntu:24.04
LABEL org.opencontainers.image.source="https://github.com/byby-corp/bybylang"
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential ca-certificates curl glslc libvulkan1 xz-utils \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL --retry 3 https://nim-lang.org/download/nim-2.2.10-linux_x64.tar.xz -o /tmp/nim.tar.xz \
    && echo "0a3a38752e97e9d44aa479b3a7b37336dfe0176daf22ee5b5218ad0991ecd211  /tmp/nim.tar.xz" | sha256sum -c - \
    && tar -xf /tmp/nim.tar.xz -C /opt && rm /tmp/nim.tar.xz
COPY linux/ /opt/bybylang/
ENV PATH="/opt/bybylang:/opt/nim-2.2.10/bin:${PATH}" \
    BYBYLANG_NIMCACHE=/tmp/bybylang-cache
WORKDIR /work
ENTRYPOINT ["bybylang"]
CMD ["--help"]
