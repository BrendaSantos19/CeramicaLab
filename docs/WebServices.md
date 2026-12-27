# Cerâmica Lab · Web Services

## Como executar

1. Em `backend/ceramica-lab-api`, com as dependências e o acesso ao Azure SQL configurados, executar `php artisan serve --host=127.0.0.1 --port=8137`. Se a API já estiver a correr nessa porta, usar a instância existente.
2. Importar `CeramicaLab.postman_collection.json` no Postman. A variável `baseUrl` aponta para `http://127.0.0.1:8137/api`.
3. Executar a coleção. Os cinco serviços são públicos e usam GET com `Accept: application/json`. Os últimos três pedidos verificam os erros esperados. Exemplos recolhidos em 18/12/2026.

## Demonstração

Um site de oficinas pode apresentar os temas, filtrar os modelos para iniciantes e abrir a ficha do Gatinho Sentado. Mostrar o número de gostos de uma publicação e comparar a contagem de modelos por tema com o resultado desta consulta no Azure SQL. A junção à esquerda preserva os temas sem modelos.

~~~sql
SELECT t.id, t.nome, COUNT(m.id) AS total_modelos
FROM tema AS t
LEFT JOIN modelo AS m ON m.tema_id = t.id
GROUP BY t.id, t.nome
ORDER BY t.nome;
~~~

## 1. Temas

Lista os temas disponíveis para preencher um seletor. Sem parâmetros. Devolve id, nome e descrição de cada tema.

`GET http://127.0.0.1:8137/api/temas`

HTTP 200

~~~json
[
    {
        "id": 1,
        "nome": "Animais",
        "descricao": "Modelos inspirados em animais"
    },
    {
        "id": 4,
        "nome": "Anime",
        "descricao": "Modelos inspirados em anime"
    },
    {
        "id": 6,
        "nome": "Flores",
        "descricao": "Modelos florais"
    },
    {
        "id": 7,
        "nome": "Jogos",
        "descricao": "Personagens e objetos de jogos"
    },
    {
        "id": 5,
        "nome": "Miniaturas Realistas",
        "descricao": "Peças detalhadas e realistas"
    },
    {
        "id": 3,
        "nome": "Natal",
        "descricao": "Modelos para época de natal"
    },
    {
        "id": 2,
        "nome": "Objetos decorativos",
        "descricao": "Peças para decoração"
    }
]
~~~

## 2. Catálogo

Filtra o catálogo. Os parâmetros opcionais tema, nivel e page aceitam inteiros positivos. pesquisa procura no título até 150 caracteres. O array data contém até 10 modelos. Use total e last_page para paginar. Sem correspondências, data vem vazio.

`GET http://127.0.0.1:8137/api/modelos?tema=1&nivel=1`

HTTP 200

~~~json
{
    "current_page": 1,
    "data": [
        {
            "id": 1,
            "titulo": "Gatinho Sentado",
            "descricao": "Modelo simples para iniciantes",
            "nivel_id": 1,
            "tema_id": 1,
            "card_instrucoes_url": "https://teste.com/gatinho.jpg",
            "audio_descricao_url": null,
            "pontuacao_maxima": 90,
            "nivel": {
                "id": 1,
                "nome": "Iniciante",
                "pontuacao_minima": 0,
                "pontuacao_maxima": 499,
                "ordem": 1
            },
            "tema": {
                "id": 1,
                "nome": "Animais",
                "descricao": "Modelos inspirados em animais"
            }
        }
    ],
    "first_page_url": "http://127.0.0.1:8137/api/modelos?tema=1&nivel=1&page=1",
    "from": 1,
    "last_page": 1,
    "last_page_url": "http://127.0.0.1:8137/api/modelos?tema=1&nivel=1&page=1",
    "links": [
        {
            "url": null,
            "label": "&laquo; Previous",
            "page": null,
            "active": false
        },
        {
            "url": "http://127.0.0.1:8137/api/modelos?tema=1&nivel=1&page=1",
            "label": "1",
            "page": 1,
            "active": true
        },
        {
            "url": null,
            "label": "Next &raquo;",
            "page": null,
            "active": false
        }
    ],
    "next_page_url": null,
    "path": "http://127.0.0.1:8137/api/modelos",
    "per_page": 10,
    "prev_page_url": null,
    "to": 1,
    "total": 1
}
~~~

## 3. Detalhe

Consulta a ficha de uma peça pelo ID obrigatório no caminho. Devolve título, descrição, nível, tema e pontuação máxima. As referências a imagens atuais são dados de teste.

`GET http://127.0.0.1:8137/api/modelos/1`

HTTP 200

~~~json
{
    "id": 1,
    "titulo": "Gatinho Sentado",
    "descricao": "Modelo simples para iniciantes",
    "nivel_id": 1,
    "tema_id": 1,
    "card_instrucoes_url": "https://teste.com/gatinho.jpg",
    "audio_descricao_url": null,
    "pontuacao_maxima": 90,
    "nivel": {
        "id": 1,
        "nome": "Iniciante",
        "pontuacao_minima": 0,
        "pontuacao_maxima": 499,
        "ordem": 1
    },
    "tema": {
        "id": 1,
        "nome": "Animais",
        "descricao": "Modelos inspirados em animais"
    }
}
~~~

## 4. Gostos

Conta os gostos de uma publicação ativa pelo ID obrigatório no caminho. O campo total é um inteiro. Uma publicação sem gostos devolve zero.

`GET http://127.0.0.1:8137/api/posts/1/gostos`

HTTP 200

~~~json
{
    "total": 2
}
~~~

## 5. Modelos por tema

Conta os modelos por tema para um gráfico externo. Sem parâmetros. Cada objeto contém id, nome e total_modelos. Inclui os temas sem modelos.

`GET http://127.0.0.1:8137/api/estatisticas/modelos-por-tema`

HTTP 200

~~~json
[
    {
        "id": 1,
        "nome": "Animais",
        "total_modelos": 2
    },
    {
        "id": 4,
        "nome": "Anime",
        "total_modelos": 2
    },
    {
        "id": 6,
        "nome": "Flores",
        "total_modelos": 1
    },
    {
        "id": 7,
        "nome": "Jogos",
        "total_modelos": 0
    },
    {
        "id": 5,
        "nome": "Miniaturas Realistas",
        "total_modelos": 0
    },
    {
        "id": 3,
        "nome": "Natal",
        "total_modelos": 0
    },
    {
        "id": 2,
        "nome": "Objetos decorativos",
        "total_modelos": 0
    }
]
~~~

## 6. Filtro inválido

Um filtro inválido devolve 422 e identifica o campo em errors.

`GET http://127.0.0.1:8137/api/modelos?tema=abc`

HTTP 422

~~~json
{
    "message": "The tema field must be an integer.",
    "errors": {
        "tema": [
            "The tema field must be an integer."
        ]
    }
}
~~~

## 7. Modelo inexistente

Um ID de modelo inexistente devolve 404.

`GET http://127.0.0.1:8137/api/modelos/999999`

HTTP 404

~~~json
{
    "message": "No query results for model [App\\Models\\Modelo] 999999"
}
~~~

## 8. Post inexistente

Uma publicação inexistente ou oculta devolve 404.

`GET http://127.0.0.1:8137/api/posts/999999/gostos`

HTTP 404

~~~json
{
    "message": "No query results for model [App\\Models\\Post] 999999"
}
~~~

## Perfil e medalhas (K7)

Os pedidos privados usam o token de sessão Sanctum. O identificador do perfil corresponde ao titular autenticado.

| Método e rota | Dados e comportamento |
|---|---|
| GET /api/perfil/{id} | Perfil com nível e temas escolhidos |
| PUT /api/perfil/{id} | Atualiza nome e/ou upload_id de uma imagem de perfil do titular. O email externo não é editável. |
| POST /api/uploads | Multipart com tipo_upload=perfil e imagem até 2 MB. O cliente usa data.id da resposta 201 no PUT seguinte. |
| GET /api/uploads/{id} | Fotografia privada do titular |
| GET /api/medalhas | Lista data com requisito, estado desbloqueada e data_atribuicao quando disponível |
| GET /api/temas | Lista pública dos temas disponíveis |
| POST ou DELETE /api/utilizadores/{id}/temas | Associa ou remove o tema indicado por tema_id |
