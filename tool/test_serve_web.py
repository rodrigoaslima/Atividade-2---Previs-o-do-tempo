import io
import threading
import unittest
from http.server import ThreadingHTTPServer
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.request import urlopen

from serve_web import WeatherHandler


class Response(io.BytesIO):
    headers = {'Content-Type': 'text/xml;charset=ISO-8859-1'}


class ServerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(('127.0.0.1', 0), WeatherHandler)
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
        cls.base = f'http://127.0.0.1:{cls.server.server_port}'

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join()

    def test_search_preserves_encoding_and_limits_upstream(self):
        xml = '<cidades><nome>Jacareí</nome></cidades>'.encode('latin1')
        with patch('serve_web.urlopen', return_value=Response(xml)) as upstream:
            with urlopen(self.base + '/api/listaCidades?city=jacarei') as response:
                self.assertEqual(response.read(), xml)
                self.assertIn('ISO-8859-1', response.headers['Content-Type'])
            upstream.assert_called_once_with('https://servicos.cptec.inpe.br/XML/listaCidades?city=jacarei', timeout=18)

    def test_forecast_uses_selected_identifier(self):
        with patch('serve_web.urlopen', return_value=Response(b'<cidade/>')) as upstream:
            with urlopen(self.base + '/api/cidade/2680/previsao.xml') as response:
                self.assertEqual(response.status, 200)
            self.assertIn('/cidade/2680/previsao.xml', upstream.call_args.args[0])

    def test_rejects_arbitrary_targets_and_invalid_queries(self):
        for path in ['/api/https://example.com', '/api/cidade/../previsao.xml', '/api/listaCidades?city=', '/api/listaCidades?city=a&url=https://example.com']:
            with self.subTest(path=path), patch('serve_web.urlopen') as upstream:
                with self.assertRaises(HTTPError) as caught:
                    urlopen(self.base + path)
                self.assertIn(caught.exception.code, [400, 404])
                upstream.assert_not_called()

    def test_service_failure_becomes_bad_gateway(self):
        with patch('serve_web.urlopen', side_effect=TimeoutError):
            with self.assertRaises(HTTPError) as caught:
                urlopen(self.base + '/api/cidade/2680/previsao.xml')
            self.assertEqual(caught.exception.code, 502)


if __name__ == '__main__':
    unittest.main()
