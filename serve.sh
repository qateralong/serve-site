#!/bin/sh
# serve-site — локальный веб-сервер для папки, в которой лежит этот скрипт.
# Работает в Linux, macOS и Windows (Git Bash / WSL).
# Сервер работает в текущем терминале, остановка — Ctrl+C.

set -eu

DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$DIR"

DEFAULT_PORT=8000

printf 'Порт для сайта [%s]: ' "$DEFAULT_PORT"
PORT=""
read -r PORT 2>/dev/null || PORT=""
[ -n "$PORT" ] || PORT=$DEFAULT_PORT

case "$PORT" in
  *[!0-9]*)
    echo "Ошибка: порт должен быть числом от 1 до 65535." >&2
    exit 1
    ;;
esac

if [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
  echo "Ошибка: порт должен быть от 1 до 65535." >&2
  exit 1
fi

if [ ! -f "$DIR/index.html" ]; then
  echo "Внимание: в папке нет index.html — корневой страницы не будет." >&2
fi

# --- ищем интерпретатор ------------------------------------------------------
PY=""
PY_ARGS=""
if command -v python3 >/dev/null 2>&1 && python3 -c "import sys" >/dev/null 2>&1; then
  PY=python3
elif command -v python >/dev/null 2>&1 && python -c "import sys" >/dev/null 2>&1; then
  PY=python
elif command -v py >/dev/null 2>&1 && py -3 -c "import sys" >/dev/null 2>&1; then
  PY=py
  PY_ARGS="-3"
fi

# --- проверяем, что порт свободен -------------------------------------------
if [ -n "$PY" ]; then
  if ! "$PY" $PY_ARGS - "$PORT" >/dev/null 2>&1 <<'PYCHECK'
import socket
import sys

sock = socket.socket()
try:
    sock.bind(("127.0.0.1", int(sys.argv[1])))
except OSError:
    sys.exit(1)
finally:
    sock.close()
PYCHECK
  then
    echo "Ошибка: порт $PORT уже занят. Запусти скрипт снова и выбери другой порт." >&2
    exit 1
  fi
fi

echo ""
echo "Сайт:       http://localhost:$PORT/"
echo "Папка:      $DIR"
echo "Остановка:  Ctrl+C"
echo ""

# --- запускаем сервер в этом же терминале -----------------------------------
if [ -n "$PY" ]; then
  exec "$PY" $PY_ARGS -m http.server "$PORT" --bind 127.0.0.1
fi

if command -v node >/dev/null 2>&1; then
  exec node -e '
const http = require("http"), fs = require("fs"), path = require("path");
const root = process.cwd();
const port = Number(process.argv[1]);
const types = {
  ".html": "text/html; charset=utf-8", ".htm": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8", ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8", ".json": "application/json; charset=utf-8",
  ".map": "application/json; charset=utf-8", ".svg": "image/svg+xml",
  ".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg",
  ".gif": "image/gif", ".webp": "image/webp", ".avif": "image/avif",
  ".ico": "image/x-icon", ".woff": "font/woff", ".woff2": "font/woff2",
  ".ttf": "font/ttf", ".otf": "font/otf", ".mp4": "video/mp4",
  ".webm": "video/webm", ".mp3": "audio/mpeg", ".ogg": "audio/ogg",
  ".wav": "audio/wav", ".wasm": "application/wasm", ".pdf": "application/pdf",
  ".txt": "text/plain; charset=utf-8", ".xml": "application/xml"
};
http.createServer(function (req, res) {
  let rel;
  try {
    rel = decodeURIComponent(new URL(req.url, "http://localhost").pathname);
  } catch (err) {
    res.writeHead(400, {"Content-Type": "text/plain; charset=utf-8"});
    return res.end("400 Bad Request");
  }
  let file = path.resolve(root, "." + rel);
  if (file !== root && !file.startsWith(root + path.sep)) {
    res.writeHead(403, {"Content-Type": "text/plain; charset=utf-8"});
    return res.end("403 Forbidden");
  }
  if (rel.endsWith("/")) file = path.join(file, "index.html");
  fs.stat(file, function (err, st) {
    if (!err && st.isDirectory() && !rel.endsWith("/")) {
      res.writeHead(301, {Location: rel + "/"});
      return res.end();
    }
    if (err || !st.isFile()) {
      res.writeHead(404, {"Content-Type": "text/plain; charset=utf-8"});
      return res.end("404 Not Found");
    }
    res.writeHead(200, {
      "Content-Type": types[path.extname(file).toLowerCase()] || "application/octet-stream",
      "Content-Length": st.size,
      "Cache-Control": "no-cache"
    });
    fs.createReadStream(file).pipe(res);
  });
}).listen(port, "127.0.0.1", function () {
  console.log("Сервер запущен: http://localhost:" + port + "/");
});
' "$PORT"
fi

echo "Ошибка: не найден Python (python3/python) или Node.js." >&2
echo "Установи Python 3 с https://python.org и запусти скрипт снова." >&2
exit 1
