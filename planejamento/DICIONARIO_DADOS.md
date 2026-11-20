# Dicionário de dados

Banco `semob` no MongoDB Atlas.

## Coleções

| Nome | Tipo | Para que serve |
| --- | --- | --- |
| `relatorios_origem` | coleção | Um documento por arquivo HTML importado: caminho, período, quantidade de linhas e hash SHA-256 |
| `relatorios_linhas` | coleção | Um documento por linha de tabela dos relatórios, com o texto original e os valores convertidos |
| `dados_consulta` | view | O que o painel lê: só registros diários, da fonte preferencial e sem o campo Motorista |
| `usuarios` | coleção | Usuários do painel |

## Campos usados pelo painel (`dados_consulta`)

| Campo | Tipo | Uso |
| --- | --- | --- |
| `data` | texto AAAA-MM-DD | Dia da operação |
| `tipo` | texto | De qual tabela do relatório veio: `operacao_diaria`, `operacao_linha_diaria`, `passageiros_diarios` ou `vendas_utilizacao` |
| `registro_diario` | booleano | Marca os registros que são de um dia (e não totais de período) |
| `fonte_preferencial` | booleano | Marca qual relatório vale quando o mesmo dia aparece em mais de um |
| `valores.Linha` | texto | Código da linha |
| `valores.kmTotal` | Decimal128 | Quilômetros rodados |
| `valores.nrViagensRealiz` | inteiro | Viagens realizadas (tabela do município) |
| `valores.nrViagens` | inteiro | Viagens (tabela por linha) |
| `valores.nrVeiculos` | inteiro | Veículos em operação no dia |
| `valores.Catraca` | inteiro | Passageiros que pagaram na catraca |
| `valores.Antecipados` | inteiro | Passageiros com crédito antecipado |
| `valores.Não Pagantes` | inteiro | Passageiros com gratuidade |
| `valores.Total Vendas` | Decimal128 | Vendas de créditos em reais |

## Coleção `usuarios`

| Campo | Tipo | Uso |
| --- | --- | --- |
| `usuario` | texto, único | Nome de login, em minúsculas |
| `nome` | texto | Nome que aparece no painel |
| `senha` | texto | Hash no formato `pbkdf2$iterações$sal$hash` |
| `perfil` | texto | `consulta`, `gestor` ou `admin` |
| `ativo` | booleano | Usuário desativado não entra |
| `atualizado_em` | data | Última alteração |

## De onde sai cada indicador

| Indicador | Cálculo |
| --- | --- |
| Quilometragem | soma de `kmTotal` |
| Viagens | `nrViagensRealiz` no total do município; `nrViagens` por linha |
| Passageiros pagantes | `Catraca` + `Antecipados` |
| Passageiros não pagantes | `Não Pagantes` |
| Vendas de créditos | soma de `Total Vendas` |
| Veículos em operação | maior `nrVeiculos` em um dia do período |

Quando o mesmo dia tem a tabela do município e a tabela por linha, o total geral usa a do município. As duas nunca são somadas.
