# syntax=mirror.gcr.io/docker/dockerfile:1-labs
## p25reflector
## G4KLX's P25Reflector, from nostar/DVReflectors - G4KLX removed it from g4klx/P25Clients in
## Feb 2023 (aa9ded6); DVReflectors carries on from that last commit (version 20210912) with fixes
## (Log.cpp buffer 501 -> 540, PR #16). The weekly upstream check tracks P25_GIT_REF.
FROM mirror.gcr.io/library/alpine:latest AS build

ARG P25_GIT_REF=8b10868da61bbf89304f56495076ddfd733ef672

RUN apk add --no-cache build-base linux-headers

ADD https://github.com/nostar/DVReflectors.git#${P25_GIT_REF} /src

## the 2021 code predates newer gcc no longer pulling <cstdint> in transitively
RUN cd /src/P25Reflector \
    && make -j"$(nproc)" \
        CFLAGS="-O2 -Wall -DHAVE_LOG_H -DUDP_SOCKET_MAX=2 -std=c++0x -pthread -include cstdint" \
    && strip P25Reflector

FROM mirror.gcr.io/library/alpine:latest

ENV TERM="xterm" LANG="C.UTF-8" LC_ALL="C.UTF-8" TZ="UTC"
## runtime settings - see README
ENV P25_PORT="41000" \
    P25_ID_URL="https://www.pistar.uk/downloads/DMRIds.dat" P25_ID_RELOAD="24" \
    P25_LOG_LEVEL="1" P25_DEBUG="0" \
    P25_LOG_FILE="off" P25_LOG_FILE_LEVEL="2" P25_LOG_KEEP_DAYS="7"

RUN apk add --no-cache libstdc++ libgcc curl tzdata \
    && adduser -D -H -s /sbin/nologin mmdvm \
    && mkdir -p /p25 /usr/local/share/p25 /var/log/p25reflector \
    && chown mmdvm:mmdvm /p25 /var/log/p25reflector

COPY --from=build /src/P25Reflector/P25Reflector /usr/local/bin/
## fallback id list for when the download fails at start
COPY --from=build /src/P25Reflector/DMRIds.dat /usr/local/share/p25/DMRIds.dat
COPY --chmod=755 run.sh /usr/local/bin/run.sh

## log files for the dashboard (P25_LOG_FILE=on) - share this volume with p25dashboard
VOLUME /var/log/p25reflector
EXPOSE 41000/udp
USER mmdvm
WORKDIR /p25
ENTRYPOINT ["/usr/local/bin/run.sh"]
