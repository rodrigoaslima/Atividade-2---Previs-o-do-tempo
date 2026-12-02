import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../services/weather_service.dart';
import 'forecast_screen.dart';

class SearchScreen extends StatefulWidget {
  final WeatherService? service;
  final ForecastStorage? storage;
  const SearchScreen({super.key, this.service, this.storage});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  late final WeatherService service = widget.service ?? WeatherService();
  late final ForecastStorage storage = widget.storage ?? ForecastStorage();
  List<City> cities = [];
  Forecast? saved;
  bool loading = false, searched = false, restoring = true;
  String? error;
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final result = await storage.read();
      if (mounted) setState(() => saved = result);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Não foi possível ler os dados salvos. Você pode pesquisar normalmente.',
        );
      }
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  Future<void> search() async {
    if (loading) return;
    if (controller.text.trim().isEmpty) {
      setState(() => error = 'Digite o nome de uma cidade.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
      cities = [];
      searched = false;
    });
    try {
      final result = await service.search(controller.text);
      if (mounted) {
        setState(() {
          cities = result;
          searched = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is WeatherException
              ? e.message
              : 'Não foi possível pesquisar. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> open(City city, {Forecast? cached}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ForecastScreen(
          city: city,
          service: service,
          storage: storage,
          cached: cached,
        ),
      ),
    );
    if (mounted) await restore();
  }

  @override
  void dispose() {
    controller.dispose();
    if (widget.service == null) service.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Previsão do tempo')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(
              Icons.wb_sunny_outlined,
              size: 64,
              color: Color(0xff176b87),
            ),
            const SizedBox(height: 20),
            Text(
              'Como estará o tempo?',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Pesquise uma cidade brasileira para conferir os próximos dias.',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => search(),
              decoration: const InputDecoration(
                labelText: 'Nome da cidade',
                hintText: 'Ex.: Jacareí',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: loading ? null : search,
              icon: const Icon(Icons.search),
              label: const Text('Buscar cidade'),
            ),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Buscando cidades',
                  ),
                ),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (searched && cities.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Nenhuma cidade encontrada. Confira o nome e tente novamente.',
                ),
              ),
            if (cities.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Selecione a cidade',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ...cities.map(
                (city) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_city),
                    title: Text(city.label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(city),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            if (restoring) const LinearProgressIndicator(),
            if (saved != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(saved!.city.label),
                  subtitle: Text(
                    'Última consulta salva • ${dateLabel(saved!.updated)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(saved!.city, cached: saved),
                ),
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
