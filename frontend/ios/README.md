# Preparação do iPhone

O projeto usa o identificador pt.ceramicalab.ceramicaLab. Confirmar no Xcode antes de configurar os fornecedores.

1. Num Mac, abrir Runner.xcworkspace e configurar a equipa de assinatura. Confirmar o acesso ao Keychain para o armazenamento seguro.
2. Criar um cliente Google iOS para o identificador da aplicação. Copiar Flutter/GoogleLocal.xcconfig.example para Flutter/GoogleLocal.xcconfig e preencher os dois valores do cliente iOS. Manter GOOGLE_CLIENT_ID como o cliente Web validado pelo Laravel.
3. Confirmar no registo Microsoft o retorno pt.ceramicalab.login://callback e usar os mesmos parâmetros MICROSOFT_CLIENT_ID e MICROSOFT_TENANT_ID do Android.
4. Usar uma API_URL HTTPS acessível pelo iPhone, incluindo /api. Executar flutter pub get e flutter run com os parâmetros do projeto. O encaminhamento USB do Android não se aplica.
5. Validar login repetido com cada conta, recuperação da sessão, seleção da fotografia, cancelamento, recorte, gravação e reabertura do perfil.

O projeto iOS foi preparado no Windows. Assinatura, autenticação, permissões e execução no dispositivo ainda precisam de validação.
