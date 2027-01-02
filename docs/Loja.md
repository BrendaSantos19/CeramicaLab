# Loja · K10

## Vender e consultar anúncios

Em **Loja → Submeter à venda**, seleciona uma peça concluída da tua conta e de nível permitido. Define o título, a fotografia, os custos, o contacto e a quantidade (1 a 9999). A descrição é opcional. O preço é unitário e inclui os portes. A sugestão de preço é opcional e usa apenas a peça selecionada e os custos. A aplicação aceita preço manual com a IA desligada.

Após o envio ou uma edição, o anúncio fica oculto até aprovação. A interface de análise administrativa pertence ao K11. Em **Os meus anúncios**, o vendedor pode editar ou remover anúncios elegíveis. A venda parcial mantém o anúncio ativo. Ao vender a última unidade, o vendedor conserva o histórico e pode criar um novo anúncio da mesma peça, sujeito a nova avaliação.

**Comprar** abre a ficha. A aplicação prepara uma mensagem para email ou WhatsApp. O comprador decide se a envia. O pagamento e a entrega são combinados fora da aplicação. O vendedor confirma a quantidade vendida. A antiga rota de compra simulada não participa neste fluxo.

## API Laravel

As rotas usam o prefixo /api. Apenas o catálogo e a consulta de produto são públicos nesta lista.

| Método | Caminho | Função |
|---|---|---|
| GET | /produtos e /produtos/{id} | Catálogo e detalhe |
| GET | /pecas-para-venda | Peças elegíveis |
| POST | /produtos/sugerir-preco | Estimativa opcional |
| POST | /produtos | Envio para avaliação |
| GET | /meus-anuncios | Anúncios da conta |
| PUT ou DELETE | /produtos/{id} | Editar ou remover |
| GET | /produtos/{id}/contacto | Contacto do vendedor para comprador autenticado |
| POST | /produtos/{id}/vendas | Quantidade vendida e quantidade anterior para detetar conflitos |

O Laravel guarda contactos, unidades disponíveis e vendidas em ficheiros cifrados no disco privado local, na pasta contactos. Preservar os ficheiros e a chave APP_KEY em armazenamento seguro e persistente. O ficheiro e o SQL têm mecanismos de gravação independentes. Em caso de interrupção, verificar ambos antes de repetir operações. A aplicação trata registos antigos sem ficha como uma unidade. Não publicar chaves, contactos ou configurações locais no Git.

## Ensaio no tablet

Com a API local na porta 8137 e o redirecionamento USB ativo, executar em frontend

~~~powershell
flutter run --no-pub -t lib/main.dart --dart-define-from-file=config.tablet.json --dart-define=LOJA_ENSAIO=true
~~~

Só a Loja usa dados temporários neste modo de depuração. A autenticação continua real. Criar um anúncio de cinco unidades sem descrição, simular aprovação e comparar o preço com outro cartão da mesma fila. Verificar no detalhe uma única quantidade. Registar uma venda de duas unidades e confirmar que a peça continua bloqueada para novo anúncio. Vender as três restantes e voltar a selecionar a mesma peça. Confirmar que o anúncio anterior permanece no histórico.

O ensaio de contacto pode abrir uma aplicação externa. Usar apenas contactos próprios. Para regressar à Loja normal, reiniciar sem a opção LOJA_ENSAIO. Os testes automatizados usam dados locais. O ensaio não comprova o funcionamento da aprovação administrativa em produção.