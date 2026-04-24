FROM ubuntu:24.04 AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    curl \
    git \
    libssl-dev \
    zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

RUN git clone https://github.com/TelegramMessenger/MTProxy /app/MTProxy
WORKDIR /app/MTProxy

RUN make


# Runtime image
FROM ubuntu:24.04 AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
    iproute2 \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/telegram

COPY --chmod=755 ./run.sh /run.sh
COPY --from=builder /app/MTProxy/objs/bin/mtproto-proxy /usr/local/bin/mtproto-proxy

# Pre-download configs
RUN curl -s https://core.telegram.org/getProxyConfig -o /etc/telegram/backend.conf
RUN curl -s https://core.telegram.org/getProxySecret -o /etc/telegram/secrets

ENTRYPOINT ["/run.sh"]
