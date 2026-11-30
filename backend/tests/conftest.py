import pytest
from fastapi.testclient import TestClient

from backend.config.database import Settings
from backend.main import create_app
from backend.services.auth import create_token


def auth_headers(settings, username="demo", profile="consulta"):
    token, _ = create_token(settings, {"usuario": username, "nome": "Teste", "perfil": profile})
    return {"Authorization": "Bearer " + token}


@pytest.fixture
def settings(tmp_path):
    return Settings(source="demo", report_dir=tmp_path)


@pytest.fixture
def anonymous(settings):
    """Cliente sem login."""
    with TestClient(create_app(settings)) as c:
        yield c


@pytest.fixture
def client(settings):
    """Cliente já autenticado, usado pelos testes das telas e relatórios."""
    with TestClient(create_app(settings), headers=auth_headers(settings)) as c:
        yield c


@pytest.fixture
def admin(settings):
    """Cliente autenticado como administrador."""
    with TestClient(create_app(settings), headers=auth_headers(settings, profile="admin")) as c:
        yield c
