
# syntax=docker/dockerfile:1
FROM node:24-bookworm-slim

ENV NODE_ENV=production \
    HOME=/home/pi \
    PORT=8080 \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    PIP_BREAK_SYSTEM_PACKAGES=1

# ── Системные пакеты ────────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    ca-certificates \
    git \
    ripgrep \
    curl \
    jq \
    wget \
    unzip \
    libatomic1 \
    python3 \
    python3-pip \
    python3-venv \
    neomutt \
    msmtp \
    pandoc \
    && rm -rf /var/lib/apt/lists/*

# ── Пользователь ───────────────────────────────────────────────────
RUN useradd --create-home --shell /bin/bash pi \
    && mkdir -p /workspace /home/pi/.pi/agent /ms-playwright \
    && chown -R pi:pi /workspace /home/pi \
    && chmod -R a+rwX /ms-playwright

WORKDIR /workspace

# ── Node.js пакеты ─────────────────────────────────────────────────
RUN npm install -g \
    @earendil-works/pi-coding-agent \
    @watercol/pi-web-ui \
    @playwright/mcp@0.0.86

# Проверка установки
RUN pi --version && \
    node --version && \
    npm --version

# ── Playwright Chromium ────────────────────────────────────────────
RUN node -e "console.log(require.resolve('playwright', {paths: ['/usr/local/lib/node_modules/@playwright/mcp']}))"

RUN node /usr/local/lib/node_modules/@playwright/mcp/node_modules/playwright/cli.js install --with-deps chromium \
    && chmod -R a+rwX /ms-playwright \
    && rm -rf /var/lib/apt/lists/*

# ── Python ─────────────────────────────────────────────────────────
RUN pip3 install --no-cache-dir \
    uv \
    requests \
    httpx \
    beautifulsoup4 \
    lxml \
    readability-lxml \
    markdownify \
    html2text \
    pandas \
    openpyxl \
    pypdf \
    pdfplumber \
    python-docx \
    python-pptx \
    pyyaml \
    rich \
    tqdm \
    pillow \
    imapclient \
    yt-dlp

# ── Исправление прав npm ───────────────────────────────────────────
USER root

RUN mkdir -p /home/pi/.npm /home/pi/.pi/agent/npm \
    && chown -R pi:pi /home/pi \
    && chmod -R u+rwX /home/pi

# ── Pi пакеты ──────────────────────────────────────────────────────
USER pi

ENV NPM_CONFIG_CACHE=/home/pi/.npm

RUN pi install npm:pi-playwright --approve && \
    pi install npm:pi-web-access --approve

# ── MCP конфигурация ───────────────────────────────────────────────
RUN printf '%s\n' \
    '{' \
    '  "$schema": "https://pi.dev/schemas/mcp.schema.json",' \
    '  "mcpServers": {' \
    '    "playwright": {' \
    '      "command": "playwright-mcp",' \
    '      "args": ["--headless", "--isolated", "--caps", "pdf", "--output-dir", "/workspace/.playwright"],' \
    '      "description": "Browser automation"' \
    '    }' \
    '  }' \
    '}' \
    > /home/pi/.pi/agent/mcp.json

# ── Playwright для Pi ──────────────────────────────────────────────
RUN node /home/pi/.pi/agent/npm/node_modules/playwright/cli.js install chromium

# ── Файлы запуска ──────────────────────────────────────────────────
USER root

COPY pi-resume /usr/local/bin/pi-resume
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 755 /usr/local/bin/pi-resume /usr/local/bin/entrypoint.sh

RUN chown -R pi:pi /home/pi/.pi /workspace

USER pi

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
