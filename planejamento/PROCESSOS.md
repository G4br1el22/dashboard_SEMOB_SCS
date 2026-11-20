# Processo atual e processo com o painel

## Como é hoje

1. A Smart Data consolida os dados da operação dos ônibus.
2. Ela envia por e-mail relatórios em HTML: diários, quinzenais e mensais.
3. Alguém da SEMOB abre os arquivos, procura os números e monta as somas.
4. Os números são levados para os gestores em apresentações ou planilhas.

Os problemas desse processo são o tempo gasto, o risco de somar o mesmo dia duas vezes (o relatório mensal repete o que já veio no diário) e a demora para perceber quando algo sai do normal.

## Como fica com o painel

1. Os relatórios HTML recebidos são colocados em uma pasta.
2. O importador lê os arquivos, converte os valores e grava no MongoDB. Cada arquivo fica registrado com o seu hash, então importar duas vezes não duplica nada.
3. A view `dados_consulta` entrega só os registros diários e sem o nome dos motoristas.
4. O usuário entra no painel com login e escolhe período e linha.
5. A API calcula os indicadores e o aplicativo mostra na tela.
6. Quando precisar, o usuário gera um PDF ou uma planilha do mesmo período.

O diagrama da arquitetura está em [modelos/arquitetura.mmd](modelos/arquitetura.mmd) e a sequência de uma consulta em [modelos/consulta.mmd](modelos/consulta.mmd).

## O que ainda é manual

A importação continua sendo iniciada por uma pessoa, porque os arquivos chegam por e-mail. O acesso direto aos dados da Smart Data foi apontado pela SEMOB como o principal desafio do projeto e ficou no backlog.
