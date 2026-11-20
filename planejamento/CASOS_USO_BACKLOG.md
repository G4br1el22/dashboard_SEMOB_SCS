# Casos de uso e backlog

## Casos de uso

| Caso | Fluxo principal | Alternativas |
| --- | --- | --- |
| UC01 Entrar no painel | Informar usuário e senha e abrir a visão geral | Senha errada: mensagem de erro. Cinco erros seguidos: bloqueio temporário. Sessão vencida: volta para o login |
| UC02 Consultar a operação | Escolher período e linha e ver os indicadores | Sem dados no período: aviso. API fora do ar: mensagem e botão de tentar novamente |
| UC03 Comparar períodos | Escolher a comparação e ver a variação em cada indicador | Período incompleto ou base zero: a variação não aparece |
| UC04 Analisar as linhas | Abrir a tela Linhas, ordenar por uma coluna e passar as páginas | Sem linhas no período: aviso |
| UC05 Gerar relatório | Escolher o período, gerar PDF ou XLSX e baixar | Sem dados: a geração é recusada |
| UC06 Apresentar na TV | Ligar o modo apresentação e deixar o painel trocar de tela sozinho | — |
| UC07 Importar relatórios | Rodar o importador na pasta com os HTML recebidos | Arquivo com colunas diferentes do esperado: é rejeitado e nada é gravado |
| UC08 Gerenciar usuários | O administrador abre a tela Usuários e cria, edita, desativa ou troca a senha de um usuário | Login repetido ou senha com menos de 8 caracteres: recusado. Quem não é administrador não vê a tela |

## Cenários de aceitação

- Dado um dia que tem relatório diário e relatório por linha, quando consulto a quilometragem geral, então o dia é contado uma vez só.
- Dado que estou sem login, quando chamo qualquer rota de dados, então recebo 401.
- Dado um token vencido, quando abro o painel, então volto para a tela de login.
- Dado o filtro na linha 101, quando abro Passageiros, então a tela mostra o município inteiro, porque não existe passageiro por linha.
- Dado um período sem nenhum dado, quando tento gerar relatório, então a geração é recusada.
- Dado um relatório já gerado, quando o servidor reinicia, então ele continua na lista para download.
- Dada uma TV Full HD ou um notebook, quando abro qualquer tela, então nada precisa de rolagem.

## Backlog (o que ficou para depois)

1. Receber os dados direto da Smart Data, sem passar por e-mail.
2. Incluir receita tarifária e custo quando a secretaria tiver essas informações.
3. Publicar em um servidor da prefeitura com HTTPS.
4. Detectar automaticamente dias fora do padrão (anomalias).
