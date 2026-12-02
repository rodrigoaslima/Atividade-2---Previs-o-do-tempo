import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../services/weather_service.dart';
import 'chart_screen.dart';

class ForecastScreen extends StatefulWidget {
  final City city;
  final WeatherService service;
  final ForecastStorage storage;
  final Forecast? cached;
  const ForecastScreen({
    super.key,
    required this.city,
    required this.service,
    required this.storage,
    this.cached,
  });
  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  Forecast? forecast;
  bool loading = false, local = false;
  String? message;
  @override
  void initState() {
    super.initState();
    forecast = widget.cached;
    local = forecast != null;
    if (forecast == null) refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    setState(() {
      loading = true;
      message = null;
    });
    try {
      final result = await widget.service.fetch(widget.city);
      if (!mounted) return;
      setState(() {
        forecast = result;
        local = false;
      });
      try {
        await widget.storage.save(result);
      } catch (_) {
        if (mounted) {
          setState(
            () => message = 'Previsão recebida, mas não foi possível salvá-la no dispositivo.',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => message = e is WeatherException
              ? e.message
              : 'Não foi possível consultar a previsão. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.city.label),
      actions: [
        IconButton(
          onPressed: loading ? null : refresh,
          tooltip: 'Atualizar previsão',
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: refresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              if (loading)
                const LinearProgressIndicator(
                  semanticsLabel: 'Consultando previsão',
                ),
              if (local)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Dados salvos no dispositivo. A previsão pode estar desatualizada. Toque em atualizar para consultar o serviço.',
                    ),
                  ),
                ),
              if (message != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(message!),
                        TextButton(
                          onPressed: loading ? null : refresh,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (forecast != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Previsão para os próximos dias',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text('Atualização do serviço: ${dateLabel(forecast!.updated)}'),
                const SizedBox(height: 16),
                if (forecast!.days.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Não há previsão disponível para esta cidade.'),
                  ),
                ...forecast!.days.map(
                  (day) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                day.icon,
                                color: const Color(0xff176b87),
                                size: 36,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dateLabel(day.date),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(day.description),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 24,
                            runSpacing: 8,
                            children: [
                              Text('↓ Mínima: ${temperature(day.min)}'),
                              Text('↑ Máxima: ${temperature(day.max)}'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Índice UV: ${day.uv == null ? 'Não informado' : day.uv.toString()}',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (forecast!.days.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChartScreen(forecast: forecast!),
                        ),
                      ),
                      icon: const Icon(Icons.show_chart),
                      label: const Text('Ver gráfico de temperaturas'),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Fonte dos dados: CPTEC/INPE',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
