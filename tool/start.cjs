const { spawn, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
process.chdir(root);
const windows = process.platform === 'win32';
const candidates = windows ? [['py', '-3'], ['python'], ['python3']] : [['python3'], ['python']];
const python = candidates.find(([command, ...args]) =>
  spawnSync(command, [...args, '-c', 'import sys; sys.exit(sys.version_info < (3, 10))'], { stdio: 'ignore' }).status === 0);
if (!python) {
  console.error('Instale Python 3.10 ou superior para executar o aplicativo Web.');
  process.exit(1);
}

function newest(file) {
  if (!fs.existsSync(file)) return 0;
  const stat = fs.statSync(file);
  return stat.isDirectory()
    ? Math.max(stat.mtimeMs, ...fs.readdirSync(file).map(name => newest(path.join(file, name))))
    : stat.mtimeMs;
}
const output = 'build/web/main.dart.js';
const changed = Math.max(...['lib', 'web', 'pubspec.yaml', 'pubspec.lock'].map(newest));
if (!fs.existsSync(output) || changed > fs.statSync(output).mtimeMs) {
  console.log('Preparando aplicativo Web...');
  const result = spawnSync('flutter', ['build', 'web', '--release', '--no-web-resources-cdn', '--no-wasm-dry-run'], {
    stdio: 'inherit', shell: windows,
  });
  if (result.error) console.error('Não foi possível executar Flutter. Verifique a instalação e o PATH.');
  if (result.status !== 0) process.exit(result.status || 1);
}
const [command, ...args] = python;
const server = spawn(command, [...args, 'tool/serve_web.py', '--open'], { stdio: 'inherit' });
server.on('error', error => { console.error(error.message); process.exitCode = 1; });
server.on('exit', code => { process.exitCode = code || 0; });
for (const signal of ['SIGINT', 'SIGTERM']) {
  process.on(signal, () => server.kill(signal));
}
