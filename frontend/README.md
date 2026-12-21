# Cerâmica Lab — Frontend Flutter

Aplicação móvel para aprendizagem de cerâmica fria.

## Tecnologias

- Flutter
- Dart
- Google Sign-In
- Flutter AppAuth
- Flutter Secure Storage

## Requisitos

- Flutter SDK
- Android SDK
- Emulador Android ou dispositivo físico
- Backend Laravel configurado e em execução

## Instalação

```bash
flutter pub get
```

## Configuração

Copiar o ficheiro config.example.json e criar os ficheiros
locais necessários, preenchendo os identificadores OAuth.

### Emulador Android

Ficheiro: config.dev.json

API_URL: http://10.0.2.2:8137/api

```bash
flutter run --dart-define-from-file=config.dev.json
```

### Dispositivo Android físico

Ficheiro: config.tablet.json

API_URL: http://127.0.0.1:8137/api

Ativar a depuração USB e ligar o dispositivo ao computador.

```bash
adb devices
adb reverse tcp:8137 tcp:8137
flutter run --dart-define-from-file=config.tablet.json
```

Caso existam vários dispositivos, seleccionar o pretendido
através da opção -d seguida do identificador.

## Testes

```bash
flutter analyze
flutter test
dart tool/verificar.dart
```

O último comando necessita da API Laravel em execução.

## Gerar APK de desenvolvimento

```bash
flutter build apk --debug --dart-define-from-file=config.dev.json
```

## Funcionalidades atualmente disponíveis

- Catálogo de modelos.
- Filtros por tema.
- Consulta de detalhes.
- Autenticação Google no Android.
- Autenticação Microsoft.
- Persistência e encerramento de sessão.

## Documentação

- [Autenticação](../docs/Autenticacao.md)
- [Web Services](../docs/WebServices.md)

## Estado

Projeto académico em desenvolvimento.
A plataforma Android encontra-se em validação.
A configuração para iOS está pendente.