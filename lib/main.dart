import 'package:flutter/material.dart';

import 'screens/search_screen.dart';
import 'services/weather_service.dart';

void main() => runApp(const WeatherApp());

class WeatherApp extends StatelessWidget {
  final WeatherService? service;
  final ForecastStorage? storage;
  const WeatherApp({super.key, this.service, this.storage});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Previsão do tempo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff176b87)),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xfff3f7fa),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: SearchScreen(service: service, storage: storage),
  );
}
