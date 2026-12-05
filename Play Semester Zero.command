#!/bin/zsh
set -eu
cd -- "$(dirname -- "$0")/play"
exec python3 - <<'PY'
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.request import urlopen
import webbrowser

for port in range(8796, 8806):
    address = f"http://127.0.0.1:{port}/"
    try:
        server = ThreadingHTTPServer(("127.0.0.1", port), SimpleHTTPRequestHandler)
    except OSError:
        try:
            with urlopen(address, timeout=1) as response:
                if b"<title>Semester Zero</title>" in response.read(8192):
                    webbrowser.open(address)
                    break
        except OSError:
            pass
        continue
    print(f"Semester Zero is running at {address}\nKeep this window open while playing.", flush=True)
    webbrowser.open(address)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    break
else:
    raise SystemExit("Ports 8796–8805 are in use. Close an earlier local server and try again.")
PY
