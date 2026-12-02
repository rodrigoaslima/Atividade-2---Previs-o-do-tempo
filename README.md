# Previsão do tempo

Aplicativo Flutter para consultar a previsão de cidades brasileiras com dados do CPTEC/INPE.

## Funcionalidades

- Pesquisa por nome, com normalização de acentos e seleção da cidade e UF.
- Consulta ao endpoint de quatro dias usando o identificador retornado pelo serviço.
- Exibição de todos os dias recebidos, com data, condição do tempo, ícone, temperaturas mínima e máxima e índice UV, quando informado.
- Data de atualização fornecida pelo serviço.
- Atualização pelo botão da barra superior ou arrastando a lista para baixo.
- Gráfico de linhas com mínimas e máximas, legenda e tabela de temperaturas.
- Navegação entre pesquisa, previsão e gráfico.
- Armazenamento da última consulta para acesso sem conexão.
- Indicadores de carregamento e mensagens para cidades não encontradas, ausência de previsão, problemas de conexão, serviço indisponível e respostas inválidas.
- Tratamento de campos ausentes e siglas desconhecidas.

## Início rápido

Com Node.js, Flutter e Python 3.10+ instalados:

```bash
git clone https://github.com/rodrigoaslima/Atividade-2---Previs-o-do-tempo.git
cd Atividade-2---Previs-o-do-tempo
npm start
```

O comando prepara a versão Web quando necessário, inicia o servidor e abre o navegador em http://127.0.0.1:8080. Não é necessário executar `npm install`. Para encerrar, pressione Ctrl+C. `npm run dev` executa o mesmo comando. Após alterar o código, encerre e execute novamente para recompilar.

## Plataformas e execução

O mesmo código Flutter atende Android, Linux, Windows e Web. Requer Flutter 3.47.3, Dart 3.13 e as ferramentas da plataforma escolhida. As versões das bibliotecas estão fixadas em `pubspec.lock`.

```bash
flutter pub get
flutter doctor
flutter devices
```

### Android

Configure o Android Studio/SDK e conecte um celular com depuração USB ou inicie um emulador. Para licenças pendentes, execute `flutter doctor --android-licenses`.

```bash
flutter run -d <identificador-do-android>
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`. O acesso à internet já está permitido no manifesto e utiliza HTTPS.

### Linux

Em Ubuntu/Mint, instale as ferramentas de compilação:

```bash
sudo apt-get update
sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev
flutter run -d linux
flutter build linux --release
```

Execute `build/linux/x64/release/bundle/previsao_tempo`. Ao distribuir, mantenha toda a pasta `bundle`, incluindo `lib` e `data`. A máquina de destino precisa das bibliotecas GTK 3 e de um ambiente gráfico.

Como alternativa, com Docker e Flutter instalados, execute `./tool/build_linux_docker.sh`. Ele compila em Ubuntu 24.04 e gera `dist/previsao-tempo-linux-x64.tar.gz`, sem instalar ferramentas no sistema principal. Extraia o pacote e execute `./previsao_tempo`. O pacote é destinado a Linux x64 com glibc 2.39 ou mais recente.

### Windows

Compile em Windows com Flutter e Visual Studio com a carga de trabalho **Desenvolvimento para desktop com C++**, incluindo o Windows SDK.

```powershell
flutter pub get
flutter run -d windows
flutter build windows --release
```

Execute `build/windows/x64/runner/Release/previsao_tempo.exe`. Distribua a pasta `Release` inteira, incluindo DLLs e `data`. Se necessário, instale o Microsoft Visual C++ Redistributable x64 na máquina de destino. [Requisitos de plataformas do Flutter](https://docs.flutter.dev/platform-integration).

### Web

```bash
flutter build web --release --no-web-resources-cdn
python3 tool/serve_web.py
```

No Windows, o segundo comando também pode ser executado como `py tool/serve_web.py`. Abra **http://127.0.0.1:8080**. É necessário Python 3.10 ou superior; o servidor usa somente a biblioteca padrão.

O CPTEC não envia cabeçalhos CORS que permitam a consulta diretamente pelo navegador. O servidor entrega `build/web` e encaminha apenas a busca de cidades e a previsão pela rota `/api/`, preservando os bytes e a codificação do XML. Não abra o arquivo `index.html` diretamente nem use um servidor estático isolado para as consultas.

Para testar uma compilação de desenvolvimento no navegador:

```bash
flutter build web --debug --no-web-resources-cdn
python3 tool/serve_web.py
```

Para disponibilizar na rede local, use `python3 tool/serve_web.py --host 0.0.0.0`. Para hospedagem pública, execute esse servidor atrás de um proxy HTTPS ou implemente as mesmas rotas na infraestrutura de hospedagem. O endereço da API pode ser alterado por `--dart-define=WEATHER_API_BASE_URL=https://seu-dominio/api/`. O servidor incluído é simples e destinado a execução local; produção exige infraestrutura adequada.

### Compilação automática

O workflow `.github/workflows/build.yml` gera artefatos separados para Android, Linux, Windows e Web em runners compatíveis. Após enviar o repositório ao GitHub, execute **Actions → Compilar versões → Run workflow**. A versão Windows é compilada no runner Windows. O artefato Web contém a interface e o servidor Python; extraia-o e execute `python3 tool/serve_web.py`.

## Pacotes gerados

Os pacotes locais ficam em `dist/` (fora do controle de versão):

- `previsao-tempo-android.apk`: instalação no Android.
- `previsao-tempo-linux-x64.tar.gz`: executável Linux e bibliotecas.
- `previsao-tempo-web.zip`: aplicativo Web e servidor de consultas.

Para Windows, compile a pasta `windows/` na própria plataforma ou baixe o artefato `previsao-tempo-windows` gerado pelo workflow do GitHub. O executável Windows deve ser compilado em Windows.

## Bibliotecas

| Biblioteca | Uso |
| --- | --- |
| `http` | Requisições HTTP com limite de espera de 20 segundos |
| `xml` | Leitura e validação das respostas XML |
| `shared_preferences` | Armazenamento local da última previsão |
| `diacritic` | Remoção dos acentos no parâmetro de pesquisa |
| `fl_chart` | Gráfico de temperaturas |
| `flutter_test` | Testes de serviço, persistência e navegação |
| `flutter_lints` | Análise estática do código |

## Persistência local

A última previsão recebida com sucesso é armazenada na chave `last_forecast` do `SharedPreferences`, em JSON. No navegador, o SharedPreferences utiliza o armazenamento local da origem; Android e desktop usam o armazenamento da plataforma. O registro contém o identificador, nome e UF da cidade e o XML completo da previsão, preservando os dados fornecidos pelo serviço.

Ao abrir o aplicativo, a tela inicial mostra um cartão com a última consulta salva. Ao selecioná-lo, a previsão é exibida sem necessidade de conexão e com aviso de que os dados podem estar desatualizados. A atualização online é acionada pelo usuário. Uma consulta bem-sucedida substitui a anterior; falhas de rede preservam os dados existentes. Registros locais corrompidos são descartados sem impedir novas buscas. Se houver falha de gravação, a previsão recebida continua visível com uma mensagem informativa.

## Organização

```text
lib/
  main.dart
  models/weather.dart
  services/weather_service.dart
  screens/search_screen.dart
  screens/forecast_screen.dart
  screens/chart_screen.dart
test/
  weather_test.dart
  fixtures/
tool/
  start.cjs
  serve_web.py
  test_serve_web.py
  build_linux_docker.sh
android/
linux/
windows/
web/
docs/screenshots/
```

## Fonte dos dados

Documentação oficial: [Serviço XML do CPTEC/INPE](https://servicos.cptec.inpe.br/XML/).

- Localidades: `https://servicos.cptec.inpe.br/XML/listaCidades?city=nome`
- Previsão: `https://servicos.cptec.inpe.br/XML/cidade/{id}/previsao.xml`

A interpretação das siglas segue a tabela oficial. O leitor reconhece XML em ISO-8859-1 e UTF-8. Valores numéricos ausentes ou inválidos são apresentados como não informados; pontos ausentes interrompem a linha correspondente no gráfico.

## Verificação

```bash
flutter analyze
flutter test
python3 -m unittest discover -s tool -p 'test_*.py'
```

Os testes utilizam respostas controladas e verificam normalização da busca, uso do identificador selecionado, codificação de caracteres, interpretação dos dias, campos ausentes, respostas inválidas, indisponibilidade, persistência e navegação.

## Capturas de tela

Capturas renderizadas em testes de interface, utilizando respostas reais de Jacareí/SP consultadas em 02/12/2026 e armazenadas em `test/fixtures`. Os testes não dependem da disponibilidade do serviço.

### Pesquisa de cidades

<img src="docs/screenshots/busca.png" alt="Busca por Jacareí e seleção da cidade" width="330">

### Previsão dos dias retornados

<img src="docs/screenshots/previsao.png" alt="Previsão de Jacareí com temperaturas e índice UV" width="330">

### Gráfico de temperaturas

<img src="docs/screenshots/grafico.png" alt="Gráfico comparando temperaturas mínimas e máximas" width="330">

### Navegador em tela ampla

<img src="docs/screenshots/web.png" alt="Gráfico no navegador com dados reais de Jacareí" width="800">

Para atualizar as capturas de teste após alterações na interface:

```bash
flutter test --update-goldens
```
