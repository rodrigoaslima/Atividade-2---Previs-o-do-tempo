import 'package:flutter/material.dart';
import 'package:xml/xml.dart';

String field(XmlElement node, String name) =>
    node.getElement(name)?.innerText.trim() ?? '';
double? number(String value) {
  final parsed = double.tryParse(value.replaceAll(',', '.'));
  return parsed != null && parsed.isFinite ? parsed : null;
}

String dateLabel(String value) {
  final date = DateTime.tryParse(value);
  return date == null
      ? 'Data não informada'
      : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String temperature(double? value) => value == null
    ? 'Não informada'
    : '${value == value.roundToDouble() ? value.toInt() : value} °C';

class City {
  final String id, name, uf;
  const City(this.id, this.name, this.uf);
  String get label => uf.isEmpty ? name : '$name / $uf';
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'uf': uf};
  factory City.fromJson(Map<String, dynamic> json) =>
      City(json['id'] as String, json['name'] as String, json['uf'] as String);
}

class ForecastDay {
  final String date, code;
  final double? min, max, uv;
  const ForecastDay(this.date, this.code, this.min, this.max, this.uv);
  factory ForecastDay.fromXml(XmlElement node) => ForecastDay(
    field(node, 'dia'),
    field(node, 'tempo'),
    number(field(node, 'minima')),
    number(field(node, 'maxima')),
    number(field(node, 'iuv')),
  );
  String get description => conditions[code] ?? 'Condição não informada';
  IconData get icon {
    if (code == 't') return Icons.thunderstorm;
    if (['cl', 'ps'].contains(code)) return Icons.wb_sunny;
    if (['ne', 'g'].contains(code)) return Icons.ac_unit;
    if (code == 'nv') return Icons.foggy;
    if (['pn', 'vn'].contains(code)) return Icons.cloud_queue;
    if (['e', 'n'].contains(code)) return Icons.cloud;
    if (conditions.containsKey(code) && code != 'nd') return Icons.water_drop;
    return Icons.help_outline;
  }
}

class Forecast {
  final City city;
  final String updated, xml;
  final List<ForecastDay> days;
  const Forecast(this.city, this.updated, this.days, this.xml);
  factory Forecast.parse(City city, String xml) {
    final root = XmlDocument.parse(xml).rootElement;
    if (root.name.local != 'cidade') {
      throw const FormatException('Resposta de previsão inválida');
    }
    return Forecast(
      city,
      field(root, 'atualizacao'),
      root.findElements('previsao').map(ForecastDay.fromXml).toList(),
      xml,
    );
  }
}

const conditions = {
  'ec': 'Encoberto com chuvas isoladas',
  'ci': 'Chuvas isoladas',
  'c': 'Chuva',
  'in': 'Instável',
  'pp': 'Possibilidade de pancadas de chuva',
  'cm': 'Chuva pela manhã',
  'cn': 'Chuva à noite',
  'pt': 'Pancadas de chuva à tarde',
  'pm': 'Pancadas de chuva pela manhã',
  'np': 'Nublado e pancadas de chuva',
  'pc': 'Pancadas de chuva',
  'pn': 'Parcialmente nublado',
  'cv': 'Chuvisco',
  'ch': 'Chuvoso',
  't': 'Tempestade',
  'ps': 'Predomínio de sol',
  'e': 'Encoberto',
  'n': 'Nublado',
  'cl': 'Céu claro',
  'nv': 'Nevoeiro',
  'g': 'Geada',
  'ne': 'Neve',
  'nd': 'Não definido',
  'pnt': 'Pancadas de chuva à noite',
  'psc': 'Possibilidade de chuva',
  'pcm': 'Possibilidade de chuva pela manhã',
  'pct': 'Possibilidade de chuva à tarde',
  'pcn': 'Possibilidade de chuva à noite',
  'npt': 'Nublado com pancadas à tarde',
  'npn': 'Nublado com pancadas à noite',
  'ncn': 'Nublado com possibilidade de chuva à noite',
  'nct': 'Nublado com possibilidade de chuva à tarde',
  'ncm': 'Nublado com possibilidade de chuva pela manhã',
  'npm': 'Nublado com pancadas pela manhã',
  'npp': 'Nublado com possibilidade de chuva',
  'vn': 'Variação de nebulosidade',
  'ct': 'Chuva à tarde',
  'ppn': 'Possibilidade de pancadas de chuva à noite',
  'ppt': 'Possibilidade de pancadas de chuva à tarde',
  'ppm': 'Possibilidade de pancadas de chuva pela manhã',
};
