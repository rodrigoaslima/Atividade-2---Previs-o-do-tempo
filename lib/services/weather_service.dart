import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:diacritic/diacritic.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import '../models/weather.dart';

class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);
  @override
  String toString() => message;
}

class WeatherService {
  final http.Client client;
  final Uri baseUrl;
  WeatherService({http.Client? client, Uri? baseUrl})
    : client = client ?? http.Client(),
      baseUrl = baseUrl ?? defaultBaseUrl;

  static Uri get defaultBaseUrl {
    const configured = String.fromEnvironment('WEATHER_API_BASE_URL');
    if (configured.isNotEmpty) {
      return Uri.parse(configured.endsWith('/') ? configured : '$configured/');
    }
    return kIsWeb
        ? Uri.base.resolve('api/')
        : Uri.parse('https://servicos.cptec.inpe.br/XML/');
  }

  Future<String> _get(String path, [Map<String, String>? query]) async {
    try {
      final response = await client
          .get(baseUrl.resolve(path).replace(queryParameters: query))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw const WeatherException(
          'O serviço está indisponível. Tente novamente mais tarde.',
        );
      }
      final prefix = latin1
          .decode(response.bodyBytes.take(150).toList())
          .toLowerCase();
      return prefix.contains('iso-8859-1')
          ? latin1.decode(response.bodyBytes)
          : utf8.decode(response.bodyBytes);
    } on TimeoutException {
      throw const WeatherException(
        'O serviço demorou para responder. Tente novamente.',
      );
    } on http.ClientException {
      throw const WeatherException(
        'Não foi possível conectar. Verifique sua conexão.',
      );
    } on FormatException {
      throw const WeatherException('O serviço retornou uma resposta inválida.');
    }
  }

  Future<List<City>> search(String name) async {
    final xml = await _get('listaCidades', {
      'city': removeDiacritics(name.trim()).toLowerCase(),
    });
    try {
      final root = XmlDocument.parse(xml).rootElement;
      if (root.name.local != 'cidades') throw const FormatException();
      return root
          .findElements('cidade')
          .map(
            (node) =>
                City(field(node, 'id'), field(node, 'nome'), field(node, 'uf')),
          )
          .where(
            (city) => (int.tryParse(city.id) ?? 0) > 0 && city.name.isNotEmpty,
          )
          .toList();
    } on FormatException {
      throw const WeatherException(
        'O serviço retornou uma lista de cidades inválida.',
      );
    }
  }

  Future<Forecast> fetch(City city) async {
    final xml = await _get('cidade/${city.id}/previsao.xml');
    try {
      return Forecast.parse(city, xml);
    } on FormatException {
      throw const WeatherException('O serviço retornou uma previsão inválida.');
    }
  }

  void close() => client.close();
}

class ForecastStorage {
  Future<void> save(Forecast forecast) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      'last_forecast',
      jsonEncode({'city': forecast.city.toJson(), 'xml': forecast.xml}),
    );
    if (!saved) throw StateError('Falha ao salvar previsão');
  }

  Future<Forecast?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('last_forecast');
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return Forecast.parse(
        City.fromJson(data['city'] as Map<String, dynamic>),
        data['xml'] as String,
      );
    } catch (_) {
      await prefs.remove('last_forecast');
      return null;
    }
  }
}
