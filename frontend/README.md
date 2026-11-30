# Aplicativo do painel (Flutter)

Os comandos abaixo são executados nesta pasta. Versão usada: Flutter 3.47.9 / Dart 3.13.7.

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn --dart-define=USE_MOCK=false
```

Depois do build, a própria API (pasta `backend`) serve o aplicativo. Não abra o `index.html` direto pelo arquivo.

Para desenvolver com recarga rápida, apontando para a API de demonstração:

```powershell
flutter run -d chrome --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://127.0.0.1:8766
```

A porta 8766 é a API com dados de demonstração e a 8765 é a do banco real. Com `--dart-define=USE_MOCK=true` o aplicativo roda sem nenhuma API, com dados fictícios embutidos.

Mais detalhes no README da raiz do projeto.
