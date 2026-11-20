# Requisitos

## Funcionais

| ID | Requisito | Onde está |
| --- | --- | --- |
| RF01 | Importar os relatórios HTML recebidos da Smart Data | `backend/tools/import_semob.py` |
| RF02 | Registrar de qual arquivo veio cada dado (caminho, período e hash SHA-256) | importador |
| RF03 | Guardar a linha original junto com os valores já convertidos | importador |
| RF04 | Converter datas para AAAA-MM-DD e valores para decimal exato | importador |
| RF05 | Quando houver relatório mensal e diário do mesmo dia, usar um só | importador e `services/dashboard.py` |
| RF06 | Reimportar o mesmo arquivo não cria registros duplicados | importador |
| RF07 | A consulta não devolve o nome dos motoristas | view `dados_consulta` e `repositories/data.py` |
| RF08 | Mostrar a visão geral com os indicadores do período | `/api/visao-geral`, tela Visão geral |
| RF09 | Mostrar telas de frota e viagens, passageiros, financeiro e linhas | rotas e telas correspondentes |
| RF10 | Filtrar por período, intervalo de datas, linha e dias úteis; comparar períodos | `models/schemas.py`, barra de filtros |
| RF11 | Gerar e baixar relatório em PDF e XLSX com os mesmos filtros da tela | `services/reports.py`, tela Relatórios |
| RF12 | Avisar quando não há dados, quando o período está incompleto e quando a API falha | moldura das telas |
| RF13 | Ter um modo de demonstração com dados fictícios, identificado na tela | `DemoRepository` |
| RF14 | Exigir login com usuário e senha para ver os dados | `routes/auth.py`, tela de login |
| RF15 | Caber em uma TV sem rolagem e funcionar também no celular | `core/escala.dart` |
| RF16 | Administrador cadastra, edita e desativa usuários pelo painel | `routes/users.py`, tela Usuários |

## Não funcionais

| ID | Requisito |
| --- | --- |
| RNF01 | Conexão com o MongoDB Atlas sempre com TLS |
| RNF02 | Senhas e chaves ficam em `backend/.env`, que não vai para o Git |
| RNF03 | Os dados da operação são só lidos pelo painel; a única escrita é na coleção de usuários |
| RNF04 | Senha de usuário guardada como hash (PBKDF2-SHA256 com sal); sessão por token JWT de 8 horas |
| RNF05 | Bloqueio temporário depois de cinco senhas erradas |
| RNF06 | Dinheiro e quilometragem em decimal exato, sem ponto flutuante |
| RNF07 | Consulta limitada a 366 dias e 200 mil registros, com tempo máximo de 25 segundos |
| RNF08 | Interface em português do Brasil, com números no formato brasileiro |
| RNF09 | Backend separado em camadas: rotas, serviços e repositórios |
| RNF10 | Dia sem dado não é tratado como zero |
| RNF11 | Testes automatizados na API, no importador e no aplicativo |

## Regras de cálculo

- O período padrão termina no último dia que tem dado no banco, não no dia de hoje.
- Semana, quinzena e mês são janelas de 7, 15 e 30 dias terminando nesse último dia.
- "Seg a sex" tira sábados e domingos. Feriados continuam.
- A variação percentual só aparece quando os dois períodos têm dado em todos os dias.
- Com filtro de linha, passageiros e vendas ficam vazios, porque esses dados só existem para o município inteiro.
