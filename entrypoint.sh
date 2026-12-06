#!/bin/sh
set -e
# 1) Сессии — на GCS-томе. pi и пикер pi-web-ui используют ~/.pi/agent/sessions/<--cwd---->/,
#    поэтому туда симлинк. Env PI_CODING_AGENT_SESSION_DIR при этом НЕ задаём (см. шаг 2).
if [ -d /data/sessions ]; then
  if [ -e "$HOME/.pi/agent/sessions" ] && [ ! -L "$HOME/.pi/agent/sessions" ]; then
    echo "WARNING: $HOME/.pi/agent/sessions is a real dir, sessions will NOT persist" >&2
  else
    ln -sfn /data/sessions "$HOME/.pi/agent/sessions"
  fi
fi
# 2) Разовая миграция: раньше сессии писались "плоско" в /data/sessions
for f in /data/sessions/*.jsonl; do
  [ -e "$f" ] || continue
  if head -n 1 -- "$f" | grep -q '"cwd":"/workspace"'; then mv -- "$f" /data/sessions/--workspace--/; fi
done
# 3) pi-web-ui запускает pi через обёртку (указана в env, которую pi-web-ui читает сам)
export PI_WEB_UI_PI_BIN=/usr/local/bin/pi-resume
exec node /usr/local/bin/pi-web-ui --host 0.0.0.0 --port 8080 --model zai/glm-5.4