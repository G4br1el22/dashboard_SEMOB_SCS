"""Configuração local. Este módulo nunca modifica o banco remoto."""
from dataclasses import dataclass
from pathlib import Path
import os
import secrets

from dotenv import load_dotenv
from pymongo import MongoClient

ROOT = Path(__file__).resolve().parents[2]


@dataclass(frozen=True)
class Settings:
    uri: str = ""
    database: str = "semob"
    source: str = "mongo"
    report_dir: Path = ROOT / "backend/local/reports"
    # Login
    secret: str = "segredo-apenas-para-testes"
    token_hours: int = 8
    hosts: tuple = ("localhost", "127.0.0.1")
    demo_user: str = "demo"
    demo_password: str = "demo"
    # Administrador inicial: entra mesmo antes de existir alguém na coleção de usuários.
    admin_user: str = ""
    admin_password: str = ""
    # Usuário comum (perfil consulta) definido do mesmo jeito. Opcional.
    viewer_user: str = ""
    viewer_password: str = ""

    @classmethod
    def load(cls):
        load_dotenv(ROOT / "backend/.env", override=False)
        source = os.getenv("SEMOB_SOURCE", "mongo")
        if source not in {"mongo", "demo"}:
            raise ValueError("SEMOB_SOURCE deve ser mongo ou demo")
        path = Path(os.getenv("SEMOB_REPORT_DIR", str(cls.report_dir)))
        hosts = tuple(h.strip() for h in os.getenv("SEMOB_HOSTS", "localhost,127.0.0.1").split(",") if h.strip())
        return cls(os.getenv("MONGODB_URI", ""), os.getenv("MONGODB_DB", "semob"),
                   source, path if path.is_absolute() else ROOT / path,
                   secret=load_secret(), token_hours=int(os.getenv("SEMOB_TOKEN_HORAS", "8")),
                   hosts=hosts, demo_user=os.getenv("SEMOB_DEMO_USUARIO", "demo"),
                   demo_password=os.getenv("SEMOB_DEMO_SENHA", "demo"),
                   admin_user=os.getenv("SEMOB_ADMIN_USUARIO", ""),
                   admin_password=os.getenv("SEMOB_ADMIN_SENHA", ""),
                   viewer_user=os.getenv("SEMOB_CONSULTA_USUARIO", ""),
                   viewer_password=os.getenv("SEMOB_CONSULTA_SENHA", ""))


def load_secret():
    """Chave que assina os tokens. Vem do .env ou de um arquivo local criado na primeira execução."""
    secret = os.getenv("SEMOB_SECRET", "")
    if secret:
        return secret
    path = ROOT / "backend/local/secret.key"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(secrets.token_urlsafe(48), encoding="utf-8")
    return path.read_text(encoding="utf-8").strip()


class DataUnavailable(Exception):
    """Erro público sanitizado; nunca inclui URI, documentos ou senha."""


def connect(settings):
    if not settings.uri or "USUARIO:SENHA" in settings.uri:
        raise DataUnavailable("MongoDB não configurado. Execute Configurar MongoDB.cmd na pasta do projeto.")
    try:
        return MongoClient(settings.uri, tls=True, tlsAllowInvalidCertificates=False,
                           tlsAllowInvalidHostnames=False, serverSelectionTimeoutMS=7000,
                           connectTimeoutMS=7000, socketTimeoutMS=30000, maxPoolSize=5,
                           retryWrites=False, appname="semob-dashboard-leitura")
    except Exception:
        raise DataUnavailable("Configuração MongoDB inválida. Confira a configuração local.") from None
