from dataclasses import replace

from fastapi.testclient import TestClient

from backend.main import create_app
from backend.services.auth import create_token, hash_password, read_token, verify_password

LOGIN = {"usuario": "demo", "senha": "demo"}


def test_senha_e_guardada_como_hash():
    stored = hash_password("minha-senha")
    assert "minha-senha" not in stored
    assert verify_password("minha-senha", stored)
    assert not verify_password("outra", stored)
    assert not verify_password("minha-senha", "formato-invalido")
    assert hash_password("minha-senha") != stored  # o sal muda a cada vez


def test_login_devolve_token_e_dados_do_usuario(anonymous):
    response = anonymous.post("/api/auth/login", json=LOGIN)
    assert response.status_code == 200
    body = response.json()
    assert body["usuario"] == "demo"
    assert "senha" not in body
    me = anonymous.get("/api/auth/eu", headers={"Authorization": "Bearer " + body["token"]})
    assert me.json()["usuario"] == "demo"


def test_login_nao_diferencia_maiusculas_no_usuario(anonymous):
    assert anonymous.post("/api/auth/login", json={"usuario": "DEMO", "senha": "demo"}).status_code == 200


def test_senha_errada_e_usuario_inexistente_dao_a_mesma_resposta(anonymous):
    wrong = anonymous.post("/api/auth/login", json={"usuario": "demo", "senha": "errada"})
    unknown = anonymous.post("/api/auth/login", json={"usuario": "ninguem", "senha": "demo"})
    assert wrong.status_code == unknown.status_code == 401
    assert wrong.json() == unknown.json()


def test_rotas_exigem_login(anonymous):
    for route in ["visao-geral", "passageiros", "frota-viagens", "financeiro", "linhas", "relatorios", "status"]:
        assert anonymous.get("/api/" + route).status_code == 401
    assert anonymous.post("/api/relatorios/gerar", json={"tipo": "operacional_pdf"}).status_code == 401
    assert anonymous.get("/api/health").status_code == 200  # só informa que o serviço está no ar


def test_token_invalido_ou_expirado_e_recusado(anonymous, settings):
    assert anonymous.get("/api/visao-geral", headers={"Authorization": "Bearer abc.def.ghi"}).status_code == 401
    expired, _ = create_token(settings, {"usuario": "demo"}, minutes=-1)
    assert anonymous.get("/api/visao-geral", headers={"Authorization": "Bearer " + expired}).status_code == 401
    forged, _ = create_token(replace(settings, secret="outro-segredo"), {"usuario": "demo"})
    assert anonymous.get("/api/visao-geral", headers={"Authorization": "Bearer " + forged}).status_code == 401


def test_bloqueio_apos_varias_senhas_erradas(anonymous):
    for _ in range(5):
        assert anonymous.post("/api/auth/login", json={"usuario": "demo", "senha": "x"}).status_code == 401
    assert anonymous.post("/api/auth/login", json=LOGIN).status_code == 429


def test_link_de_download_vale_so_para_o_relatorio_gerado(client, anonymous):
    report = client.post("/api/relatorios/gerar", json={"tipo": "operacional_pdf", "periodo": "mes"}).json()
    other = client.post("/api/relatorios/gerar", json={"tipo": "operacional_xlsx", "periodo": "mes"}).json()
    url = client.get(f"/api/relatorios/{report['id']}/link").json()["url"]
    assert anonymous.get(url).status_code == 200  # o navegador baixa sem o cabeçalho de login
    assert anonymous.get(f"/api/relatorios/{report['id']}/download").status_code == 401
    key = url.split("chave=")[1]
    assert anonymous.get(f"/api/relatorios/{other['id']}/download?chave={key}").status_code == 401


def test_token_de_download_nao_abre_as_telas(client, anonymous, settings):
    report = client.post("/api/relatorios/gerar", json={"tipo": "operacional_pdf", "periodo": "mes"}).json()
    key = client.get(f"/api/relatorios/{report['id']}/link").json()["url"].split("chave=")[1]
    assert read_token(settings, key) is None
    assert anonymous.get("/api/visao-geral", headers={"Authorization": "Bearer " + key}).status_code == 401
