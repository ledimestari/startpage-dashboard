FROM python:3.12-slim

# tzdata so TIMEZONE (e.g. Europe/Helsinki) always resolves.
RUN apt-get update \
    && apt-get install -y --no-install-recommends tzdata \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY serve_dashboard ./
COPY static ./static

# config.env, motd.txt, services.json and nas_disk.txt are read from
# /data (mount your existing folder there). The server always listens
# on 0.0.0.0:2954 inside the container, whatever HOST and PORT say in
# config.env; choose the host side port in compose.yaml instead.
ENV STARTPAGE_DATA_DIR=/data \
    STARTPAGE_HOST=0.0.0.0 \
    STARTPAGE_PORT=2954 \
    PYTHONUNBUFFERED=1

EXPOSE 2954

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["python3", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:2954/api/motd', timeout=3)"]

CMD ["python3", "/app/serve_dashboard"]
