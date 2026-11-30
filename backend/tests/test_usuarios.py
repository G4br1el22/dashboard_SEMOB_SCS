from dataclasses import replace

from fastapi.testclient import TestClient

from backend.main import create_app

NOVO = {"usuario": "Maria.Silva", "nome": "Maria Silva", "senha": "senha-de-teste", "perfil": "consulta"}


def entrar(client, usuario, senha):
    return client.post("/api/auth/login", json={"usuario": usuario, "senha": senha})


def test_so_administrador_gerencia_usuarios(client, anonymous):
    assert anonymous.get("/api/usuarios").status_code == 401
    assert client.get("/api/usuarios").status_code == 403
    assert client.post("/api/usuarios", json=NOVO).status_code == 403
    assert client.put("/api/usuarios/demo", json={"ativo": False}).status_code == 403


def test_administrador_cria_usuario_que_consegue_entrar(admin, anonymous):
    assert admin.post("/api/usuarios", json=NOVO).status_code == 201
    listed = admin.get("/api/usuarios").json()["usuarios"]
    assert [u["usuario"] for u in listed] == ["demo", "maria.silva"]
    assert all("senha" not in u for u in listed)
    login = entrar(admin, "maria.silva", NOVO["senha"])
    assert login.status_code == 200
    assert login.json()["perfil"] == "consulta"


def test_login_repetido_e_dados_invalidos_sao_recusados(admin):
    assert admin.post("/api/usuarios", json=NOVO).status_code == 201
    assert admin.post("/api/usuarios", json=NOVO).status_code == 409
    assert admin.post("/api/usuarios", json={**NOVO, "usuario": "outro", "senha": "curta"}).status_code == 422
    assert admin.post("/api/usuarios", json={**NOVO, "usuario": "com espaço"}).status_code == 422
    assert admin.post("/api/usuarios", json={**NOVO, "usuario": "outro", "perfil": "dono"}).status_code == 422


def test_usuario_desativado_nao_entra_e_pode_ser_reativado(admin):
    admin.post("/api/usuarios", json=NOVO)
    assert admin.put("/api/usuarios/maria.silva", json={"ativo": False}).status_code == 200
    assert entrar(admin, "maria.silva", NOVO["senha"]).status_code == 401
    assert admin.put("/api/usuarios/maria.silva", json={"ativo": True}).status_code == 200
    assert entrar(admin, "maria.silva", NOVO["senha"]).status_code == 200


def test_troca_de_senha_e_de_perfil(admin):
    admin.post("/api/usuarios", json=NOVO)
    changes = {"senha": "nova-senha-de-teste", "perfil": "admin", "nome": "Maria S."}
    assert admin.put("/api/usuarios/maria.silva", json=changes).status_code == 200
    assert entrar(admin, "maria.silva", NOVO["senha"]).status_code == 401
    login = entrar(admin, "maria.silva", "nova-senha-de-teste").json()
    assert (login["perfil"], login["nome"]) == ("admin", "Maria S.")


def test_administrador_nao_tira_o_proprio_acesso(admin):
    assert admin.put("/api/usuarios/demo", json={"ativo": False}).status_code == 400
    assert admin.put("/api/usuarios/demo", json={"perfil": "consulta"}).status_code == 400
    assert admin.put("/api/usuarios/demo", json={"nome": "Outro nome"}).status_code == 200


def test_editar_usuario_inexistente_da_404(admin):
    assert admin.put("/api/usuarios/ninguem", json={"ativo": False}).status_code == 404


def test_usuario_demo_e_administrador(settings):
    with TestClient(create_app(settings)) as c:
        body = entrar(c, "demo", "demo").json()
        assert body["perfil"] == "admin"
        assert c.get("/api/usuarios", headers={"Authorization": "Bearer " + body["token"]}).status_code == 200


def test_administrador_inicial_entra_sem_depender_da_colecao(settings):
    # Banco real sem conexão configurada: só o administrador do .env consegue entrar.
    real = replace(settings, source="mongo", uri="", admin_user="Chefe", admin_password="senha-do-servidor",
                   viewer_user="fiscal", viewer_password="senha-do-fiscal")
    with TestClient(create_app(real)) as c:
        login = entrar(c, "chefe", "senha-do-servidor")
        assert login.status_code == 200
        assert login.json()["perfil"] == "admin"
        headers = {"Authorization": "Bearer " + login.json()["token"]}
        assert entrar(c, "chefe", "errada").status_code == 401
        assert entrar(c, "outro", "qualquer-senha").status_code == 503
        common = entrar(c, "fiscal", "senha-do-fiscal")
        assert common.json()["perfil"] == "consulta"
        assert c.get("/api/usuarios", headers={"Authorization": "Bearer " + common.json()["token"]}).status_code == 403
        assert c.get("/api/usuarios", headers=headers).status_code == 503
        assert c.put("/api/usuarios/chefe", json={"nome": "X Y"}, headers=headers).status_code == 400
        assert c.post("/api/usuarios", headers=headers, json={**NOVO, "usuario": "chefe"}).status_code == 409
