# Rastreabilidade

Ligação entre requisito, código e teste. Os requisitos estão em [REQUISITOS.md](REQUISITOS.md).

| Requisito | Código | Teste |
| --- | --- | --- |
| RF01 a RF06 | `backend/tools/import_semob.py` | `backend/tools/test_import_semob.py` (5 testes) |
| RF05 | `services/dashboard.py` | `test_precedence_does_not_double_count` |
| RF07 | `repositories/data.py` | `test_mongo_query_projection_and_no_writes`, `test_contract_routes` |
| RF08, RF09 | `main.py`, `services/dashboard.py`, telas | `test_contract_routes`; testes de tela do aplicativo |
| RF10 | `models/schemas.py`, `widgets/barra_filtros.dart` | `test_invalid_filters`, `test_weekdays_and_line_filter`, `test_comparison_uses_complete_periods` |
| RF11 | `services/reports.py`, `screens/relatorios.dart` | `test_xlsx_export_matches_same_filters_and_persists`, `test_pdf_is_valid_and_download_unknown_is_404` |
| RF12 | `widgets/tela_painel.dart` | `test_empty_period_and_empty_export`; "erro da API mostra a mensagem e deixa tentar de novo" |
| RF13 | `repositories/data.py` (`DemoRepository`) | `test_mongo_unconfigured_is_503_not_demo` |
| RF14, RNF04 | `routes/auth.py`, `services/auth.py`, `screens/login.dart` | `backend/tests/test_auth.py` (9 testes); "login valida campos vazios e mostra o erro da API" |
| RNF05 | `services/auth.py` (`LoginAttempts`) | `test_bloqueio_apos_varias_senhas_erradas` |
| RF16 | `routes/users.py`, `repositories/users.py`, `screens/usuarios.dart` | `backend/tests/test_usuarios.py` (9 testes); "administrador cria um usuário pela tela" |
| RF15 | `core/escala.dart` | "todas as telas cabem sem rolagem" em notebook, TV Full HD, 16:10 e 4:3; "todas as telas abrem no celular" |
| RNF06, RNF10 | `repositories/data.py`, `services/dashboard.py` | `test_decimal128_precision_and_missing_field`, `test_partial_interval_and_no_fabricated_comparison` |
| RNF02 | `tools/configurar_banco.py` | `backend/tests/test_configuration.py` |
