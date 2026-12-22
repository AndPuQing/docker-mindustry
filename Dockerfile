# Build a minimal Java 17 runtime with only the modules needed by the server.
FROM alpine:3.25 AS jre-builder

RUN apk add --no-cache openjdk17-jdk binutils && \
    jlink \
        --add-modules java.base,java.logging,java.management,java.naming,jdk.httpserver,jdk.unsupported,jdk.crypto.ec \
        --strip-debug \
        --no-header-files \
        --no-man-pages \
        --compress=2 \
        --output /opt/jre

FROM alpine:3.25 AS builder

ARG VERSION
RUN if [ -z "$VERSION" ]; then echo "VERSION build-arg is required" >&2; exit 1; fi

ENV SERVER_PATH=/mindustry
WORKDIR ${SERVER_PATH}

RUN set -eu; \
    for attempt in 1 2 3; do \
        wget -q -T 30 -O server-release.jar \
            "https://github.com/Anuken/Mindustry/releases/download/${VERSION}/server-release.jar" && break; \
        [ "$attempt" = 3 ] && exit 1; \
        sleep 5; \
    done

FROM alpine:3.25

ARG VERSION
LABEL maintainer="AndPuQing <me@puqing.work>" \
      org.opencontainers.image.source="https://github.com/AndPuQing/docker-mindustry" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.description="Mindustry dedicated server"

ENV SERVER_PATH=/mindustry \
    JAVA_HOME=/opt/jre \
    PATH="/opt/jre/bin:${PATH}"

RUN mkdir -p ${SERVER_PATH}/config
WORKDIR ${SERVER_PATH}

COPY --from=jre-builder /opt/jre /opt/jre
COPY --from=builder ${SERVER_PATH}/server-release.jar .

VOLUME ${SERVER_PATH}/config
EXPOSE 6567/tcp 6567/udp

ENTRYPOINT ["/opt/jre/bin/java", "-jar", "/mindustry/server-release.jar"]
CMD ["host"]
