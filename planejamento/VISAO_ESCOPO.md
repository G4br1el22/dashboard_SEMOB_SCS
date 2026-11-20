# Visão e escopo

## Problema

A SEMOB de São Caetano do Sul fiscaliza o transporte coletivo do município. Os dados da operação chegam da empresa que consolida as informações (Smart Data) como relatórios HTML anexados em e-mails, separados por dia, quinzena e mês. Para saber quantos passageiros foram transportados em uma semana, por exemplo, alguém precisa abrir vários arquivos e somar na mão. Fica difícil perceber um desvio rápido e também apresentar os números ao secretário e ao prefeito.

## Objetivo

Um painel que mostre os dados da operação de forma consolidada, por período e por linha, sem depender de abrir os relatórios um a um.

## Quem usa

- **Gestores da SEMOB**: acompanham os números gerais e levam para reuniões.
- **Equipe técnica e fiscais**: olham linha por linha e geram relatórios.
- **Smart Data**: fornece os relatórios de origem. Não usa o painel.
- **Moradores**: não usam o painel, mas são quem se beneficia de uma fiscalização melhor.

## O que o projeto faz

- Importa os relatórios HTML para o MongoDB, sem duplicar dados quando o mesmo arquivo é importado de novo.
- Mostra quilometragem, viagens, passageiros pagantes e não pagantes e vendas de créditos.
- Filtra por dia, semana, quinzena, mês ou intervalo de datas, por linha e por dias úteis.
- Compara com o período anterior ou com o mesmo período do ano anterior.
- Gera relatório em PDF e planilha XLSX com os mesmos filtros da tela.
- Exige login.
- Funciona em TV, computador e celular.

## O que ficou de fora

- Buscar os dados direto na Smart Data. Hoje a importação parte dos arquivos recebidos.
- Receita tarifária, custo, ocupação e pontualidade. Os relatórios recebidos não trazem esses dados.
- Aplicativo para o passageiro.
- Envio automático de relatórios por e-mail.
- Publicação na internet. O painel roda na rede da secretaria.
