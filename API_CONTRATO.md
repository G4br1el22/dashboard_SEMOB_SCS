# Contrato da API

A mesma API atende o aplicativo e a geração de relatórios. Com o banco real ela fica em http://127.0.0.1:8765 e, no modo demonstração, em http://127.0.0.1:8766. A documentação interativa (OpenAPI) fica em /docs.

## Login

Todas as rotas abaixo, menos `/api/health` e `/api/auth/login`, exigem o cabeçalho `Authorization: Bearer <token>`. Sem token válido a resposta é 401.

| Método e caminho | Resposta |
| --- | --- |
| POST /api/auth/login | Recebe `{"usuario": "...", "senha": "..."}`. Devolve `token`, `expira_em`, `usuario`, `nome` e `perfil`. 401 se usuário ou senha estiverem errados; 429 depois de cinco erros seguidos. |
| GET /api/auth/eu | Dados do usuário do token. |

O token é um JWT assinado com HS256 e vale 8 horas (`SEMOB_TOKEN_HORAS`). A senha fica no banco só como hash PBKDF2-SHA256.

## Usuários

Rotas exclusivas do perfil `admin`; outros perfis recebem 403.

| Método e caminho | Resposta |
| --- | --- |
| GET /api/usuarios | `{"usuarios": [...]}` com `usuario`, `nome`, `perfil` e `ativo`. A senha nunca é devolvida. |
| POST /api/usuarios | Cria um usuário. Recebe `usuario` (3 a 40 caracteres, sem espaços), `nome`, `senha` (mínimo 8) e `perfil` (`consulta` ou `admin`). 409 se o login já existir. |
| PUT /api/usuarios/{usuario} | Altera `nome`, `senha`, `perfil` ou `ativo`; só os campos enviados mudam. 404 se não existir; 400 se o administrador tentar desativar ou rebaixar a si mesmo. |

## Rotas

| Método e caminho | Resposta |
| --- | --- |
| GET /api/health | Processo disponível, fonte e presença de configuração. Não comprova acesso ao banco. |
| GET /api/status | Fonte e última data operacional disponível; 503 se consulta indisponível. |
| GET /api/visao-geral | Indicadores, séries, linhas, cobertura, avisos e diário. |
| GET /api/passageiros | Mesmo objeto de consulta, consumido pelo painel de passageiros. |
| GET /api/frota-viagens | Mesmo objeto, incluindo resumo de frota com campos anuláveis. |
| GET /api/financeiro | Mesmo objeto, incluindo vendas_creditos separadas de receita. |
| GET /api/linhas | Mesmo objeto, incluindo linhas e mesmos filtros temporais. |
| GET /api/relatorios | tipos, recentes, fonte, data_inicio e data_fim. |
| POST /api/relatorios/gerar | 201 e metadados do arquivo persistido. |
| GET /api/relatorios/{id}/link | Devolve `{"url": ...}` com um link de download que vale 2 minutos. |
| GET /api/relatorios/{id}/download | PDF/XLSX com Content-Disposition attachment; 404 se inexistente. Aceita o token no cabeçalho ou a `chave` do link temporário. |

## Filtros

Os GETs analíticos e a listagem de relatórios aceitam: periodo=dia|semana|quinzena|mes|datas; comparacao=nenhuma|periodo_anterior|ano_anterior; dias_uteis=true|false; linha opcional de até 80 caracteres. Padrões: dia, nenhuma, false e todas as linhas. Parâmetros desconhecidos são rejeitados.

Quando periodo=datas, data_inicio e data_fim são obrigatórias, no formato YYYY-MM-DD, com limites inclusivos e até 366 dias. Para outros períodos, não enviar essas duas datas. Dia/semana/quinzena/mês representam janelas de 1/7/15/30 dias até a última data disponível, sem associação artificial à data atual. Segunda a sexta não exclui feriados.

Comparação anterior usa janela contígua de igual duração; ano anterior troca o ano e ajusta 29/02 para 28/02. Percentual só existe com cobertura completa em ambas as janelas e base diferente de zero. O relatório recebe os mesmos filtros no corpo JSON, além de tipo=operacional_pdf|operacional_xlsx.

## Dados analíticos

Campos de metadados: data_inicio, data_fim e ultima_data_disponivel são datas ISO; granularidade é dia; fonte é mongo ou demo; consultado_em é timestamp UTC; sincronizado_em é null porque não há medição de ingestão automática; sem_dados é booleano e avisos é lista de textos.

Indicadores quilometragem, viagens, pagantes, nao_pagantes, vendas_creditos, receita e custo têm esta estrutura:

```json
{"valor":"1296.75","variacao":null,"sparkline":["1296.75"],"parcial":false,"dias_observados":1,"dias_esperados":1}
```

Decimais são strings JSON exatas ou null. O Dart aceita essas strings e números para visualização. Zero observado continua sendo "0"; ausência usa null. Totais parciais somam apenas dias observados e informam cobertura, sem sparkline ou comparação enganosa. Receita e custo permanecem null até haver fonte e regra de negócio homologadas; Total Vendas não é receita tarifária.

serie contém data, rotulo dd/MM, pagantes, nao_pagantes e viagens. Datas faltantes permanecem na série com null, interrompendo os traçados. financeiro é lista vazia nesta versão, sem série inventada. diario contém uma linha por dia elegível e os valores de cada métrica, usado nas exportações.

linhas contém codigo, nome, km, viagens, pagantes, nao_pagantes, ocupacao, pontualidade e status. Campos numéricos podem ser null. codigo é string e nome é "Linha <codigo>" sem inventar itinerário. Sem fonte homologada, ocupacao e pontualidade são null e status é indisponivel. O filtro de linha exclui totais municipais sem Linha.

frota contém total, em_operacao, em_manutencao, idade_media e meta_idade. Apenas em_operacao é derivável do máximo diário de nrVeiculos; os demais campos ficam null. Não representa veículos únicos no período.

## Relatórios

A listagem retorna apenas formatos implementados, PDF e XLSX. O POST retorna id hexadecimal de 32 caracteres, titulo, formato, gerado_em UTC, fonte, data_inicio, data_fim e filtros. O conteúdo usa o mesmo serviço e filtro do dashboard; gerar não envia e-mail. Arquivos e metadados ficam locais em backend/local/reports/{fonte}, persistem entre reinícios e não são gravados no Atlas.

```json
{"tipo":"operacional_xlsx","periodo":"datas","comparacao":"nenhuma","dias_uteis":false,"data_inicio":"2026-09-01","data_fim":"2026-09-03","linha":"101"}
```

## Erros e limites

422: filtros inválidos, intervalo acima de 366 dias, tipo de relatório inválido ou exportação de período sem dados. 503: Mongo não configurado, inacessível ou consulta extensa. 404: relatório não encontrado. O JSON de erro contém detail com mensagem pública, sem URI, senha ou documentos originais.

Consultas leem no máximo 200.000 registros, com timeout de 25 segundos e cache de até 15 segundos. A projeção permite somente campos operacionais conhecidos. Não existe parâmetro para consulta MongoDB arbitrária. Por padrão a API só responde no próprio computador; para liberar na rede local use `start.ps1 -Rede`.

## Campo de viagens

Na tabela do município as viagens vêm no campo `nrViagensRealiz`; na tabela por linha, em `nrViagens`. A API escolhe o campo conforme a tabela usada em cada dia, sem somar as duas.
