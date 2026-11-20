# Testes

## O que é testado

| Conjunto | Ferramenta | Quantidade | O que cobre |
| --- | --- | --- | --- |
| API | pytest | 47 | Cálculo dos indicadores, filtros, contrato das rotas, relatórios PDF/XLSX, configuração, login e cadastro de usuários |
| Importador | unittest | 5 | Conversão de datas e decimais, rejeição de número inválido, escolha do relatório mensal e reimportação sem duplicar |
| Aplicativo | flutter test | 11 | Leitura do JSON da API, filtros, erro e nova tentativa, login, cadastro de usuário e layout sem rolagem em quatro tamanhos de tela e no celular |

Os testes usam dados fictícios e não dependem do banco real.

## Como repetir

Na raiz do projeto:

```powershell
.venv\Scripts\python.exe -m pytest -q
.venv\Scripts\python.exe -m unittest discover -s backend/tools -p test_import_semob.py
```

Na pasta `frontend`:

```powershell
flutter analyze
flutter test
```

O `Instalar SEMOB.cmd` roda tudo isso em sequência e só termina com sucesso se todos passarem.

## Conferência com o banco real

Além dos testes automatizados, os totais foram conferidos com consultas feitas direto no MongoDB. Na semana de 08 a 14/09/2026 a consulta direta, a API, a tela e o relatório exportado deram o mesmo resultado: 63.081,40 km e 8.029 viagens. A soma das viagens por linha também bate com o total do município.
