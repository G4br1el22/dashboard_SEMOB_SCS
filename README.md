# Painel de Operação do Transporte — SEMOB São Caetano do Sul

Projeto Integrador Interdisciplinar (TTI206, 2026/2) do Instituto Mauá de Tecnologia, feito para a Secretaria Municipal de Mobilidade Urbana de São Caetano do Sul.

A SEMOB recebe os dados do transporte coletivo em relatórios HTML enviados por e-mail. Este projeto lê esses relatórios, guarda os dados no MongoDB e mostra tudo em um painel: quilometragem, viagens, passageiros pagantes e não pagantes e vendas de créditos, por dia, semana, quinzena, mês ou qualquer intervalo de datas.

## Telas

- **Visão geral**: os números principais do período, passageiros por dia e as linhas com mais viagens.
- **Frota e viagens**: viagens, quilometragem, média por viagem e veículos em operação.
- **Passageiros**: total, pagantes, gratuidades e os dias de maior e menor movimento.
- **Financeiro**: vendas de créditos de transporte por dia.
- **Linhas**: tabela com todas as linhas, com ordenação e páginas.
- **Relatórios**: gera PDF e planilha XLSX do período escolhido.
- **Usuários** (só para administradores): cria, edita, desativa e troca a senha de quem acessa o painel.

O painel foi pensado para ficar aberto em uma TV: em telas largas tudo cabe sem rolagem e os números crescem junto com a tela. No celular o layout vira uma coluna com rolagem normal. O botão de apresentação, na barra superior, troca de tela sozinho a cada 20 segundos.

## Tecnologias

| Parte | Tecnologia |
| --- | --- |
| Aplicativo (web e celular) | Flutter / Dart, fl_chart, dio |
| API | Python 3.13, FastAPI, PyJWT |
| Banco de dados | MongoDB Atlas |
| Importação dos relatórios | Python, lxml |
| Relatórios | reportlab (PDF) e openpyxl (XLSX) |

## Como rodar no Windows

Precisa só do Git. Os comandos são dados na pasta do projeto, no PowerShell ou no Prompt de Comando.

```powershell
git clone https://github.com/G4br1el22/dashboard_SEMOB_SCS.git
cd dashboard_SEMOB_SCS
.\instalar
```

O `instalar` mostra um painel com o andamento e faz, nesta ordem:

1. procura o Python 3.13 e, se não houver, pergunta e instala para o usuário;
2. cria o ambiente virtual `.venv` na pasta do projeto;
3. instala as dependências da API dentro do `.venv` (`backend/requirements-lock.txt`);
4. baixa o Flutter 3.47.9 para a pasta `.tools` do projeto, se a máquina não tiver essa versão;
5. compila o aplicativo web;
6. roda os testes. A instalação só termina se todos passarem.

A primeira vez demora, principalmente pelo download do Flutter. Se alguma etapa falhar, é só corrigir e rodar `.\instalar` de novo: o que já foi feito é reaproveitado.

Depois de instalado:

```powershell
.\abrir-semob
```

Esse comando confere se existe o arquivo `backend/.env`, testa a conexão com o banco, sobe a API e abre o painel no navegador padrão (http://127.0.0.1:8765). O `.env` tem a conexão com o MongoDB Atlas e o administrador inicial; ele não vai para o repositório, e o modelo está em `backend/.env.example`. O IP da rede precisa estar liberado no Atlas.

| Comando | O que faz |
| --- | --- |
| `.\abrir-semob` | Abre o painel com os dados reais |
| `.\abrir-semob -demo` | Abre com dados fictícios, sem banco (http://127.0.0.1:8766; o usuário está em `backend/.env.example`) |
| `.\abrir-semob -rede` | Libera o acesso de outros aparelhos da mesma rede, como TV e celular, e mostra o endereço |
| `.\abrir-semob -parar` | Encerra os servidores |

No Prompt de Comando os comandos são os mesmos, sem o `.\` na frente.

### Pelo VS Code

Com as extensões Flutter e Python instaladas, a tecla F5 sobe a API e abre o aplicativo no Chrome. As configurações ficam em `.vscode/launch.json`, que não vai para o repositório. Um exemplo:

```json
{
  "name": "App no Chrome",
  "type": "dart",
  "request": "launch",
  "program": "lib/main.dart",
  "cwd": "${workspaceFolder}/frontend",
  "deviceId": "chrome",
  "toolArgs": ["--dart-define=API_BASE_URL=http://127.0.0.1:8766"]
}
```

## Login

Toda rota de dados exige login. A senha é guardada no banco apenas como hash (PBKDF2-SHA256 com sal) e o login devolve um token JWT que vale 8 horas. Depois de cinco senhas erradas seguidas o usuário fica bloqueado por alguns minutos. Existem dois perfis: **consulta**, que vê o painel e gera relatórios, e **administrador**, que também gerencia os usuários. O primeiro administrador é definido no `backend/.env` e entra mesmo com a coleção vazia; os demais são cadastrados por ele na tela Usuários e ficam na coleção `usuarios` do MongoDB. O usuário de banco da aplicação precisa de leitura e escrita nessa coleção. No modo demonstração os usuários ficam só na memória.

## Testes

O `.\instalar` roda todos os testes no fim. Para rodar à mão, na pasta do projeto:

```powershell
.venv\Scripts\python.exe -m pytest -q
.venv\Scripts\python.exe -m unittest discover -s backend/tools -p test_import_semob.py
cd frontend
..\.tools\flutter\bin\flutter analyze
..\.tools\flutter\bin\flutter test
```

São 47 testes da API, 5 do importador e 11 do aplicativo. Os do aplicativo conferem, entre outras coisas, que nenhuma tela precisa de rolagem em quatro tamanhos de tela (notebook, TV Full HD, 16:10 e 4:3).

## Organização das pastas

```
instalar.cmd         prepara o projeto na máquina
abrir-semob.cmd      sobe a API e abre o painel no navegador
scripts/             os dois scripts PowerShell chamados pelos comandos acima
backend/
  main.py            aplicação FastAPI e rotas
  config/            configuração e conexão com o MongoDB
  routes/            login e cadastro de usuários
  repositories/      leitura dos dados e dos usuários
  services/          cálculo dos indicadores, senhas/tokens e relatórios
  tools/             importador dos relatórios HTML e scripts de apoio
  tests/             testes da API
frontend/
  lib/core/          tema, escala de tela, sessão e cliente HTTP
  lib/models/        modelos dos dados que vêm da API
  lib/repositories/  acesso à API (e dados fictícios para desenvolvimento)
  lib/screens/       login, as seis telas do painel e a tela de usuários
  lib/widgets/       componentes reutilizados pelas telas
  test/              testes do aplicativo
```

O contrato da API está em [API_CONTRATO.md](API_CONTRATO.md).

## Regras dos dados

- A API só lê a view `dados_consulta`, que não traz o nome dos motoristas.
- Quando existe relatório mensal e diário do mesmo dia, vale um só, para não contar em dobro.
- Passageiros pagantes = catraca + antecipados.
- Valores em dinheiro e quilometragem são tratados como decimais exatos, do banco até a tela.
- Dia sem dado não vira zero: fica vazio no gráfico e o total é marcado como parcial.
- Os relatórios recebidos trazem vendas de créditos, mas não receita tarifária nem custo. Esses indicadores só aparecem quando houver dado.

## Equipe

Gabriel Medeiros Araujo, Guilherme Nunes Furtado, Isabela Simodo Nakai, Larissa Barbosa Oliveira e Rebecca Miki Uema.
