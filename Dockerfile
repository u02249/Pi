FROM node:24-bookworm-slim

ENV NODE_ENV=production \
    HOME=/home/pi \
    PORT=8080 \
    # Единый каталог браузеров для всех вариантов Playwright (node-cli, MCP, python).
    # Не в HOME — чтобы не зависеть от примонтированных томов.
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    # Debian 12 запрещает pip писать в системный python (PEP 668). В контейнере
    # снимаем запрет — агент сможет доустанавливать пакеты в рантайме.
    PIP_BREAK_SYSTEM_PACKAGES=1

# ── Системные пакеты ─────────────────────────────────────────────────────────
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash ca-certificates git ripgrep curl jq wget unzip \
        # Python
        python3 python3-pip python3-venv \
        # Почта: neomutt — IMAP/SMTP клиент, msmtp — отправка из скриптов
        neomutt msmtp \
        # MD -> книги: pandoc (epub/fb2/docx/html; для PDF нужен движок типа wkhtmltopdf)
        pandoc \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /bin/bash pi

# ── Node: Pi, Web UI, Playwright MCP ─────────────────────────────────────────
# pi-web-access и pi-playwright здесь НЕ ставим: Pi грузит только пакеты,
# зарегистрированные в ~/.pi/agent/settings.json (см. `pi install` ниже).
RUN npm install -g --ignore-scripts \
    @earendil-works/pi-coding-agent \
    @watercol/pi-web-ui \
    @playwright/mcp@0.0.86

# Chromium + системные библиотеки для него (--with-deps вызывает apt, нужен root)
RUN node /usr/local/lib/node_modules/@playwright/mcp/node_modules/playwright/cli.js install --with-deps chromium \
    && rm -rf /var/lib/apt/lists/* \
    && chmod -R a+rwX /ms-playwright

# ── Python-библиотеки ────────────────────────────────────────────────────────
RUN pip3 install --no-cache-dir \
        uv \
        playwright \
        requests httpx beautifulsoup4 lxml readability-lxml markdownify html2text \
        pandas openpyxl pypdf pdfplumber python-docx python-pptx \
        pyyaml rich tqdm pillow imapclient \
        yt-dlp

WORKDIR /workspace

RUN mkdir -p /workspace /home/pi/.pi/agent \
    && chown -R pi:pi /workspace /home/pi

USER pi

# ── Пакеты Pi (регистрируются в ~/.pi/agent/settings.json) ──────────────────
RUN pi install npm:pi-playwright \
    && pi install npm:pi-web-access \
    # Chromium для скила pi-playwright (та же ревизия, что у MCP -> пропустится)
    && node /home/pi/.pi/agent/npm/node_modules/playwright/cli.js install chromium \
    # Chromium для Python-playwright (у него своя ревизия)
    && python3 -m playwright install chromium

# ── MCP-серверы ──────────────────────────────────────────────────────────────
RUN printf '%s\n' \
      '{', \
      '  "$schema": "https://pi.dev/schemas/mcp.schema.json",', \
      '  "mcpServers": {', \
      '    "playwright": {', \
      '      "command": "playwright-mcp",', \
      '      "args": ["--headless", "--isolated", "--caps", "pdf", "--output-dir", "/workspace/.playwright"],', \
      '      "description": "Browser automation: open pages, click, fill forms, snapshots, screenshots, PDFs, file downloads."', \
      '    }', \
      '  }', \
      '}' \
      > /home/pi/.pi/agent/mcp.json

EXPOSE 8080

# Модель можно задать здесь: ..., "--model", "glm-5.4"
ENTRYPOINT ["pi-web-ui", "--model", "glm-5.4", "--host", "0.0.0.0", "--port", "8080"]