import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/weather.dart';

class ChartScreen extends StatelessWidget {
  final Forecast forecast;
  const ChartScreen({super.key, required this.forecast});
  @override
  Widget build(BuildContext context) {
    final days = forecast.days;
    final hasValues = days.any((day) => day.min != null || day.max != null);
    List<LineChartBarData> series(bool maximum) {
      final result = <LineChartBarData>[];
      var spots = <FlSpot>[];
      void flush() {
        if (spots.isEmpty) return;
        result.add(
          LineChartBarData(
            spots: spots,
            color: maximum ? Colors.deepOrange : Colors.blue,
            barWidth: 3,
            isCurved: false,
          ),
        );
        spots = [];
      }

      for (var i = 0; i < days.length; i++) {
        final value = maximum ? days[i].max : days[i].min;
        if (value == null) {
          flush();
        } else {
          spots.add(FlSpot(i.toDouble(), value));
        }
      }
      flush();
      return result;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Temperaturas')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                forecast.city.label,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text('Atualização: ${dateLabel(forecast.updated)}'),
              const SizedBox(height: 24),
              const Wrap(
                spacing: 24,
                children: [
                  Text('● Mínima', style: TextStyle(color: Colors.blue)),
                  Text('● Máxima', style: TextStyle(color: Colors.deepOrange)),
                ],
              ),
              const SizedBox(height: 24),
              if (!hasValues)
                const Text(
                  'Não há temperaturas disponíveis para gerar o gráfico.',
                )
              else
                SizedBox(
                  height: 300,
                  child: LineChart(
                    LineChartData(
                      minX: days.length == 1 ? -0.5 : 0,
                      maxX: days.length == 1
                          ? 0.5
                          : (days.length - 1).toDouble(),
                      lineBarsData: [...series(false), ...series(true)],
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          axisNameWidget: Text('°C'),
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (value != index.toDouble() ||
                                  index < 0 ||
                                  index >= days.length) {
                                return const SizedBox.shrink();
                              }
                              final date = DateTime.tryParse(days[index].date);
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  date == null
                                      ? 'Dia ${index + 1}'
                                      : '${date.day}/${date.month}',
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const Text(
                'Temperaturas previstas em graus Celsius. Campos ausentes aparecem como “—” na tabela e interrompem a linha do gráfico.',
              ),
              const SizedBox(height: 16),
              Table(
                border: TableBorder.all(color: Colors.black12),
                children: [
                  const TableRow(
                    children: [
                      Padding(padding: EdgeInsets.all(8), child: Text('Data')),
                      Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Mínima'),
                      ),
                      Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Máxima'),
                      ),
                    ],
                  ),
                  ...days.map(
                    (day) => TableRow(
                      children:
                          [
                                dateLabel(day.date),
                                day.min == null ? '—' : temperature(day.min),
                                day.max == null ? '—' : temperature(day.max),
                              ]
                              .map(
                                (text) => Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(text),
                                ),
                              )
                              .toList(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Fonte dos dados: CPTEC/INPE',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
