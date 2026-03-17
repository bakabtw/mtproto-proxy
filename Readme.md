# MTProto Proxy (Docker)

Minimal Docker image for running Telegram MTProto proxy using the upstream MTProxy binary.


## Environment variables

Configured in [run.sh](run.sh):

- `SECRET` (**required**, unless `/data/secret` exists)  
  Format: `32hex` or `32hex,32hex,...` (up to 16 total)
- `TAG` (optional)  
  Format: `32hex`
- `FAKETLS_DOMAIN` (optional)  
  Format: valid domain, e.g. `example.com`
- `WORKERS` (optional, default: `2`)
- `DEBUG` (optional, enables shell trace)

## Run with Docker

Build image locally:

```bash
docker build -t mtproto-proxy .
```

Run:

```bash
docker run -d \
  --name mtproto-proxy \
  -p 443:443/tcp \
  -e SECRET=0123456789abcdef0123456789abcdef \
  -e WORKERS=2 \
  mtproto-proxy
```

With optional FakeTLS + tag:

```bash
docker run -d \
  --name mtproto-proxy \
  -p 443:443/tcp \
  -e SECRET=0123456789abcdef0123456789abcdef \
  -e TAG=0123456789abcdef0123456789abcdef \
  -e FAKETLS_DOMAIN=example.com \
  mtproto-proxy
```

## Persist secret via volume

Instead of `SECRET`, provide `/data/secret`:

```bash
mkdir -p ./data
echo "0123456789abcdef0123456789abcdef" > ./data/secret

docker run -d \
  --name mtproto-proxy \
  -p 443:443/tcp \
  -v "$(pwd)/data:/data" \
  mtproto-proxy
```
