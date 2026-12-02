import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:previsao_tempo/main.dart';
import 'package:previsao_tempo/models/weather.dart';
import 'package:previsao_tempo/services/weather_service.dart';

void main() {
  final cities = File('test/fixtures/cidades.xml').readAsStringSync();
  final xml = File('test/fixtures/previsao.xml').readAsStringSync();
  const city = City('2680', 'Jacareí', 'SP');
  setUpAll(() async {
    final font = FontLoader('Roboto')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('test/fonts/DejaVuSans.ttf').readAsBytesSync(),
          ),
        ),
      );
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Busca normaliza acentos e preserva o identificador do serviço',
    () async {
      final service = WeatherService(
        client: MockClient((request) async {
          expect(request.url.queryParameters['city'], 'jacarei');
          return http.Response(
            cities,
            200,
            headers: {'content-type': 'text/xml; charset=utf-8'},
          );
        }),
      );
      final result = await service.search(' Jacareí ');
      expect(result.single.id, '2680');
      expect(result.single.name, 'Jacareí');
      service.close();
    },
  );
  test('Permite encaminhar consultas por uma base HTTP alternativa', () async {
    final service = WeatherService(
      baseUrl: Uri.parse('http://localhost:8080/api/'),
      client: MockClient((request) async {
        expect(request.url.path, '/api/listaCidades');
        expect(request.url.queryParameters['city'], 'jacarei');
        return http.Response(
          cities,
          200,
          headers: {'content-type': 'text/xml; charset=utf-8'},
        );
      }),
    );
    expect((await service.search('Jacareí')).single.id, '2680');
    service.close();
  });
  test('Decodifica ISO-8859-1', () async {
    final service = WeatherService(
      client: MockClient(
        (_) async => http.Response.bytes(
          latin1.encode(cities.replaceAll('UTF-8', 'ISO-8859-1')),
          200,
        ),
      ),
    );
    expect((await service.search('Jacareí')).single.name, 'Jacareí');
    service.close();
  });
  test('Previsão usa o código selecionado e mantém todos os dias', () async {
    final service = WeatherService(
      client: MockClient((request) async {
        expect(request.url.path, '/XML/cidade/2680/previsao.xml');
        return http.Response(
          xml,
          200,
          headers: {'content-type': 'text/xml; charset=utf-8'},
        );
      }),
    );
    final forecast = await service.fetch(city);
    expect(forecast.days.length, 4);
    expect(forecast.days.first.description, 'Chuva');
    expect(forecast.updated, '2026-12-02');
    service.close();
  });
  test('Campos ausentes, desconhecidos e valores inválidos são tolerados', () {
    final forecast = Forecast.parse(
      city,
      '<cidade><previsao><tempo>xyz</tempo><minima>NaN</minima></previsao></cidade>',
    );
    expect(forecast.days.single.min, isNull);
    expect(forecast.days.single.uv, isNull);
    expect(forecast.days.single.description, 'Condição não informada');
    expect(Forecast.parse(city, '<cidade/>').days, isEmpty);
  });
  test('Trata indisponibilidade e respostas inválidas', () async {
    for (final response in [
      http.Response('Indisponível', 503),
      http.Response('<html/>', 200),
      http.Response('<cidade>', 200),
    ]) {
      final service = WeatherService(client: MockClient((_) async => response));
      await expectLater(service.fetch(city), throwsA(isA<WeatherException>()));
      service.close();
    }
  });
  test(
    'Persiste e recupera a última previsão; descarta cache corrompido',
    () async {
      final storage = ForecastStorage();
      await storage.save(Forecast.parse(city, xml));
      expect((await storage.read())!.city.id, city.id);
      expect((await storage.read())!.days.length, 4);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_forecast', '{');
      expect(await storage.read(), isNull);
    },
  );
  testWidgets('Busca, previsão, gráfico e capturas das telas', (tester) async {
    tester.view.physicalSize = const Size(440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = WeatherService(
      client: MockClient(
        (request) async => http.Response(
          request.url.path.contains('listaCidades') ? cities : xml,
          200,
          headers: {'content-type': 'text/xml; charset=utf-8'},
        ),
      ),
    );
    await tester.pumpWidget(WeatherApp(service: service));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Jacareí');
    await tester.tap(find.text('Buscar cidade'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/busca.png'),
    );
    await tester.tap(find.text('Jacareí / SP'));
    await tester.pumpAndSettle();
    expect(find.text('Chuva'), findsNWidgets(4));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/previsao.png'),
    );
    await tester.scrollUntilVisible(
      find.text('Ver gráfico de temperaturas'),
      300,
    );
    await tester.ensureVisible(find.text('Ver gráfico de temperaturas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver gráfico de temperaturas'));
    await tester.pumpAndSettle();
    expect(find.text('Temperaturas'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../docs/screenshots/grafico.png'),
    );
    service.close();
  }, tags: ['golden']);
  testWidgets(
    'Consulta salva abre sem conexão e permanece após falha de atualização',
    (tester) async {
      final storage = ForecastStorage();
      await storage.save(Forecast.parse(city, xml));
      var requests = 0;
      final service = WeatherService(
        client: MockClient((_) async {
          requests++;
          throw http.ClientException('Sem conexão');
        }),
      );
      await tester.pumpWidget(WeatherApp(service: service, storage: storage));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jacareí / SP'));
      await tester.pumpAndSettle();
      expect(requests, 0);
      expect(
        find.textContaining('Dados salvos no dispositivo'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Atualizar previsão'));
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(find.textContaining('Verifique sua conexão'), findsOneWidget);
      expect((await storage.read())!.days.length, 4);
      service.close();
    },
  );
  testWidgets('Informa cidade não encontrada', (tester) async {
    final service = WeatherService(
      client: MockClient((_) async => http.Response('<cidades/>', 200)),
    );
    await tester.pumpWidget(WeatherApp(service: service));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Cidade inexistente');
    await tester.tap(find.text('Buscar cidade'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma cidade encontrada'), findsOneWidget);
    service.close();
  });
}
