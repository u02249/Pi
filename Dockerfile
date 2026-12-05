FROM node:24-bookworm-slim

ENV NODE_ENV=production \
    HOME=/home/pi \
    PORT=8080

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        git \
        ripgrep \
        curl \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /bin/bash pi

# Install Pi Agent and Web UI
RUN npm install -g --ignore-scripts \
    @earendil-works/pi-coding-agent \
    @watercol/pi-web-ui

WORKDIR /workspace

RUN mkdir -p /workspace /home/pi/.pi/agent \
    && chown -R pi:pi /workspace /home/pi

USER pi

EXPOSE 8080

# Start Web UI and Pi Agent
ENTRYPOINT ["pi-web-ui", "--host", "0.0.0.0", "--port", "8080"]