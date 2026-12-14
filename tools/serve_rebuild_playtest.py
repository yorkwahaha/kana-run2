"""Serve only the optional rebuild playtest bundle and its license files."""

import argparse
import functools
from pathlib import Path
import ssl
import sys


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from serve_web import Handler, Server


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8798)
    parser.add_argument("--tls", action="store_true", help="Use the project's existing local preview certificate.")
    args = parser.parse_args()
    bundle = ROOT / "build/rebuild/playtest-web"
    if not (bundle / "index.html").is_file():
        parser.error("Run python tools/export_rebuild.py --playtest first.")
    with Server((args.bind, args.port), functools.partial(Handler, directory=bundle)) as server:
        if args.tls:
            certs = ROOT / "build/certs"
            context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
            context.load_cert_chain(certs / "server.crt", certs / "server.key")
            server.socket = context.wrap_socket(server.socket, server_side=True)
        protocol = "https" if args.tls else "http"
        print(f"{protocol}://{args.bind}:{args.port}/", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
