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

### Interface

- Identidade visual baseada no protótipo Figma.
- Ecrã de boas-vindas.
- Ecrã de autenticação.
- Componentes visuais reutilizáveis.
- Adaptação a diferentes dimensões de ecrã.

### Autenticação

- Autenticação Google no Android.
- Autenticação Microsoft no Android.
- Integração com Laravel Sanctum.
- Validação de nonce na autenticação Google no Android.
- Armazenamento seguro de tokens.
- Restauro automático de sessões válidas.
- Encerramento e revogação de sessões.
- Tratamento de erros de comunicação.
- Indicadores de carregamento.

### Aprendizagem

- Catálogo de modelos ligado à API Laravel.
- Filtros por tema.
- Consulta de detalhes dos modelos.

### Validação

- Testes automatizados com `flutter test`, incluindo o perfil em 320 × 568, 390 × 844, 686 × 1097 e em orientação horizontal.
- Testes manuais realizados no HONOR Pad X8a.
- Autenticação real com Google e Microsoft.
- Validação da persistência de sessão.
- Validação da recuperação após falhas de ligação.

## Documentação

- [Autenticação](../docs/Autenticacao.md)
- [Web Services](../docs/WebServices.md)

## Estado

Projeto académico em desenvolvimento.
A plataforma Android encontra-se em validação.
A estrutura iOS está preparada. Ver [configuração e validação em iPhone](ios/README.md).
## K7 — Perfil

Em **Meu perfil**, o utilizador consulta o nível, a pontuação, as medalhas e os temas de interesse. A seleção de temas é guardada a cada toque. O botão **Terminar sessão** acompanha a deslocação do conteúdo e permanece acessível se o pedido de perfil falhar.

Em **Editar perfil**, escolher uma fotografia, ajustar o zoom e o enquadramento, confirmar o recorte e guardar. O Flutter envia um PNG quadrado de 512 × 512 com pré-visualização circular. O nome e a fotografia são apresentados após confirmação da API. Cancelar antes de guardar preserva o perfil.

### Verificação manual

1. Confirmar a sessão e abrir o perfil. Se o tablet tiver sido desligado, repor o encaminhamento com `adb reverse tcp:8137 tcp:8137`.
2. Alterar nome e fotografia e verificar o resultado sem sair do ecrã. Reabrir para confirmar a persistência.
3. Abrir uma medalha e verificar o requisito. Alterar um tema e confirmar a escolha ao regressar.
4. Deslizar até ao final dos temas e terminar sessão. A barra de navegação deve manter-se fixa.

O teste manual no HONOR Pad X8a confirmou a edição e o recorte. O ajuste final da deslocação foi verificado por testes de widgets. A execução no iPhone continua pendente.


# Como executar a aplicação nos próximos dias
Sempre que voltares a ligar o tablet, poderás seguir esta sequência.

## Terminal 1 — Backend
```bash
cd C:\CeramicaLab\backend\ceramica-lab-api

php artisan serve --host=127.0.0.1 --port=8137
```

## Terminal 2 — Frontend
```bash
cd C:\CeramicaLab\frontend

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

& $adb reverse tcp:8137 tcp:8137

flutter run --no-pub -t lib/main.dart --dart-define-from-file=config.tablet.json
```
## Ensaio local de fotografias

Com um tablet ligado, usa `flutter run --no-pub -t lib/ensaio_fotografia.dart` para testar a substituição e a segunda vista sem enviar imagens. Termina com `q` e volta a executar o comando do Terminal 2. A aplicação principal precisa do ficheiro local `config.tablet.json` durante a compilação para obter a URL da API e os identificadores de autenticação. Um reinício rápido não carrega novos parâmetros. Se houver vários dispositivos, indica o tablet com `-s` no adb e `-d` no Flutter.
