# Cerâmica Lab — Autenticação e Gestão de Sessões

## 1. Objetivo

O sistema de autenticação do Cerâmica Lab permite aos
utilizadores iniciar sessão através de fornecedores externos,
evitando o armazenamento de palavras-passe na aplicação.

A solução utiliza OAuth 2.0 e OpenID Connect para autenticação
externa e Laravel Sanctum para gestão das sessões internas.

## 2. Tecnologias utilizadas

| Tecnologia | Responsabilidade |
|---|---|
| Flutter | Interface da aplicação móvel |
| Laravel | Backend e validação da autenticação |
| Google OAuth | Autenticação através da Google |
| Microsoft Entra ID | Autenticação através da Microsoft |
| Laravel Sanctum | Gestão dos tokens de sessão |
| Firebase PHP-JWT | Validação dos tokens JWT |
| Flutter Secure Storage | Armazenamento seguro da sessão |
| Azure SQL Database | Persistência dos utilizadores |

## 3. Arquitetura da autenticação

```mermaid
flowchart TD
    A[Utilizador] --> B[Aplicação Flutter]
    B --> C{Fornecedor}
    C --> D[Google]
    C --> E[Microsoft Entra ID]
    D --> F[ID Token]
    E --> F
    F --> G[API Laravel]
    G --> H[Validação do token]
    H --> I[Azure SQL Database]
    I --> J[Laravel Sanctum]
    J --> K[Token de sessão]
    K --> L[Flutter Secure Storage]
```

## 4. Fornecedores de autenticação

### 4.1. Google

Foram configurados dois clientes OAuth no Google Cloud:

- Cliente Android, associado ao pacote e certificado da aplicação.
- Cliente Web, utilizado como identificador de audiência no backend.

Identificador Android:

`pt.ceramicalab.ceramica_lab`

A autenticação Google no Android utiliza um mecanismo
de desafio de utilização única denominado nonce.

### 4.2. Microsoft

A aplicação está registada no Microsoft Entra ID.

Suporta autenticação de contas pessoais e organizacionais,
utilizando a autoridade common e o fluxo de autorização
com PKCE.

URI de redirecionamento:

`pt.ceramicalab.login://callback`

Scopes solicitados:

- openid
- profile
- email

A disponibilidade do endereço de email depende dos dados
devolvidos pelo fornecedor.

## 5. Funcionamento da autenticação

1. O utilizador seleciona o fornecedor de autenticação.
2. Na autenticação Google Android, o Flutter solicita um nonce.
3. O fornecedor autentica o utilizador.
4. O Flutter recebe um ID Token.
5. O ID Token é enviado à API Laravel.
6. O Laravel valida o token e a identidade externa.
7. O sistema procura a identidade na base de dados.
8. Caso seja um novo utilizador, é criada uma conta de artista.
9. O Laravel Sanctum gera um token de sessão.
10. O Flutter guarda o token em armazenamento seguro.

## 6. Segurança

O backend realiza as seguintes verificações:

- Assinatura digital do JWT.
- Identificador da aplicação destinatária.
- Emissor do token.
- Data de emissão e expiração.
- Identificador externo do utilizador.
- Verificação do email Google.
- Validação do diretório e emissor Microsoft.
- Validação do emissor autorizado da chave Microsoft.
- Prevenção da reutilização de tokens.
- Estado da conta e perfil de acesso.
- Prevenção da associação automática de contas por email.
- Limitação da frequência dos pedidos.

### 6.1. Mecanismo de nonce Google

O Laravel gera um valor aleatório de 32 bytes,
representado por 64 caracteres hexadecimais.

O desafio possui as seguintes características:

- Validade de 300 segundos.
- Utilização única.
- Armazenamento temporário em cache.
- Validação através do token assinado pela Google.

O nonce é removido após o consumo e uma marca de utilização
impede o processamento simultâneo do mesmo desafio.

A configuração de desenvolvimento utiliza cache em ficheiros.
Os testes automatizados utilizam cache em memória.

Uma instalação com várias instâncias do backend deverá utilizar
uma cache partilhada com suporte a operações atómicas.

### 6.2. Gestão de sessões

Os tokens Laravel Sanctum possuem uma validade de sete dias.

O logout revoga o token da sessão atual e remove o token
guardado no dispositivo.

Os restantes dados do utilizador são preservados.

## 7. Base de dados

| Tabela | Responsabilidade |
|---|---|
| utilizador | Dados do utilizador, perfil e progressão |
| identidades | Associação entre utilizador e identidade externa |
| personal_access_tokens | Tokens de autenticação do Sanctum |

### 7.1. Tabela identidades

| Campo | Descrição |
|---|---|
| chave | Identificador derivado do emissor e subject |
| provedor | Fornecedor de autenticação |
| utilizador_id | Chave estrangeira para utilizador |

## 8. Endpoints da API

| Método | Endpoint | Autenticação | Função |
|---|---|---|---|
| POST | /api/sessao/nonce | Pública | Gerar nonce Google |
| POST | /api/sessao | Pública | Iniciar sessão |
| GET | /api/sessao | Sanctum | Consultar sessão |
| DELETE | /api/sessao | Sanctum | Terminar sessão |

### 8.1. Gerar nonce

POST /api/sessao/nonce

Exemplo de resposta simplificada:

```json
{
    "nonce": "VALOR_ALEATORIO_DE_64_CARACTERES",
    "expires_in": 300
}
```

### 8.2. Iniciar sessão

POST /api/sessao

Exemplo de pedido:

```json
{
    "provedor": "google",
    "id_token": "TOKEN_DE_IDENTIDADE"
}
```

Exemplo de resposta:

```json
{
    "nome": "Utilizador",
    "token": "TOKEN_SANCTUM"
}
```

### 8.3. Consultar sessão

GET /api/sessao

Cabeçalhos:

```http
Authorization: Bearer TOKEN_SANCTUM
Accept: application/json
```

### 8.4. Terminar sessão

DELETE /api/sessao

Cabeçalhos:

```http
Authorization: Bearer TOKEN_SANCTUM
Accept: application/json
```

Resposta esperada: HTTP 204 No Content.

## 9. Códigos de resposta HTTP

| Código | Significado |
|---|---|
| 200 | Operação realizada com sucesso |
| 204 | Sessão terminada |
| 401 | Token ou nonce inválido |
| 403 | Conta sem autorização |
| 409 | Conflito de identidade ou email |
| 422 | Dados inválidos ou incompletos |
| 429 | Limite de pedidos excedido |
| 503 | Serviço de autenticação indisponível |

## 10. Configuração do ambiente

### 10.1. Laravel

Configurar no ficheiro .env:

```env
GOOGLE_CLIENT_ID=ID_CLIENTE_WEB
MICROSOFT_CLIENT_ID=ID_CLIENTE_MICROSOFT
MICROSOFT_TENANT_ID=ID_DIRETORIO
```

Limpar a cache de configuração:

```bash
php artisan config:clear
```

Iniciar o servidor:

```bash
php artisan serve --host=127.0.0.1 --port=8137
```

### 10.2. Flutter

Criar os ficheiros locais de configuração a partir de
config.example.json, preenchendo os identificadores públicos.

Emulador Android:

```bash
flutter run --dart-define-from-file=config.dev.json
```

Dispositivo Android físico por USB:

```bash
adb reverse tcp:8137 tcp:8137
flutter run --dart-define-from-file=config.tablet.json
```

O emulador utiliza http://10.0.2.2:8137/api.

O dispositivo físico com ADB Reverse utiliza
http://127.0.0.1:8137/api.

O HTTP local destina-se exclusivamente ao desenvolvimento.
Em produção deverá ser utilizado HTTPS.

## 11. Testes automatizados

Os testes utilizam SQLite em memória, chaves RSA geradas
localmente e respostas HTTP simuladas.

Não dependem de contas reais nem modificam o Azure SQL.

Executar os testes de autenticação:

```bash
php artisan test tests/Unit/IdentidadeTest.php
```

Executar todos os testes unitários do projeto:

```bash
php artisan test tests/Unit
```

### 11.1. Cenários de autenticação testados

- Autenticação Google.
- Autenticação Microsoft.
- Emissão e revogação de tokens Sanctum.
- Rejeição de tokens inválidos.
- Prevenção de reutilização de tokens.
- Rejeição de contas bloqueadas.
- Prevenção de conflitos de identidade.
- Autenticação Microsoft de diferentes diretórios.
- Validação da correspondência entre diretório e emissor.
- Geração e expiração de nonces.
- Rejeição de nonces ausentes ou desconhecidos.
- Prevenção da reutilização de nonces.

Resultado registado em 21/12/2026:

- 11 testes de autenticação aprovados.
- 56 testes unitários Laravel aprovados no total.

## 12. Testes em dispositivo real

Dispositivo utilizado: HONOR Pad X8a, Android 16.

Foram realizados testes reais de:

- Comunicação com a API Laravel através de USB.
- Autenticação Google.
- Autenticação Microsoft.
- Criação e consulta de utilizadores no Azure SQL.
- Encerramento de sessão.
- Autenticações consecutivas com ambos os fornecedores.

## 13. Problemas encontrados e resolvidos

Durante os testes, foram identificadas falhas de autenticação
Google devido à apresentação de tokens emitidos há mais de
dez minutos, ultrapassando o limite de antiguidade definido
pelo backend.

A implementação de um nonce individual por pedido permitiu
obter tokens recentes nas autenticações seguintes.

Posteriormente, a geração e validação do desafio foram
transferidas para o backend Laravel.

A solução foi validada através de testes automatizados
e testes reais num dispositivo Android.

## 14. Limitações e trabalho futuro

- Configuração e validação da autenticação em iOS.
- Validação em ambiente de produção com HTTPS.
- Configuração dos certificados de assinatura de produção.
- Implementação de mecanismos de associação segura de contas
  externas com o mesmo endereço de email.
- Avaliação de uma cache partilhada para escalabilidade.

## 15. Atualização do K7

A validação Google admite até 10 segundos de avanço no instante de emissão (iat). Mantém a idade máxima de 600 segundos, o início de validade, a expiração e o nonce de utilização única. A margem anterior da biblioteca é reposta após a descodificação. A Microsoft mantém a validação temporal sem esta margem.

No Android e no iOS, o cliente solicita um novo nonce antes de cada autenticação Google. A compilação e os testes reais de iOS dependem da [configuração no Xcode](../frontend/ios/README.md).

Se a verificação de sessão falhar, verificar primeiro a ligação USB e o encaminhamento da porta 8137. Uma falha SQLSTATE 08001 indica um problema de ligação à base de dados que deve ser investigado separadamente.
