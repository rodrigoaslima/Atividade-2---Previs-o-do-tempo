#!/usr/bin/env python3
"""Serve o aplicativo Web e encaminha as consultas XML ao CPTEC/INPE."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import threading
import webbrowser
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, urlencode, urlsplit
from urllib.request import urlopen


class WeatherHandler(SimpleHTTPRequestHandler):
    def do_GET(self):
        route = urlsplit(self.path)
        if not route.path.startswith('/api/'):
            return super().do_GET()
        endpoint = route.path.removeprefix('/api/')
        if endpoint == 'listaCidades':
            query = parse_qs(route.query)
            city = query.get('city', [''])[0].strip()
            if not city or len(city) > 120 or set(query) != {'city'}:
                return self.send_error(400, 'Informe uma cidade válida')
            endpoint += '?' + urlencode({'city': city})
        elif not re.fullmatch(r'cidade/[1-9][0-9]{0,9}/previsao\.xml', endpoint) or route.query:
            return self.send_error(404, 'Consulta não encontrada')
        try:
            with urlopen('https://servicos.cptec.inpe.br/XML/' + endpoint, timeout=18) as response:
                body = response.read(2_000_001)
                if len(body) > 2_000_000:
                    return self.send_error(502, 'Resposta muito grande')
                self.send_response(200)
                self.send_header('Content-Type', response.headers.get('Content-Type', 'application/xml'))
                self.send_header('Cache-Control', 'no-store')
                self.send_header('Content-Length', str(len(body)))
                self.end_headers()
                self.wfile.write(body)
        except (HTTPError, URLError, TimeoutError, OSError):
            self.send_error(502, 'Não foi possível consultar o CPTEC/INPE')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--open', action='store_true', help='Abrir o navegador automaticamente')
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=8080)
    parser.add_argument('--directory', type=Path, default=Path(__file__).resolve().parent.parent / 'build/web')
    args = parser.parse_args()
    if not (args.directory / 'index.html').is_file():
        parser.error('Execute flutter build web antes de iniciar o servidor.')
    handler = partial(WeatherHandler, directory=str(args.directory.resolve()))
    server = ThreadingHTTPServer((args.host, args.port), handler)
    print(f'Previsão do tempo: http://{args.host}:{args.port}', flush=True)
    if args.open:
        threading.Timer(0.5, webbrowser.open, args=(f'http://{args.host}:{args.port}',)).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
