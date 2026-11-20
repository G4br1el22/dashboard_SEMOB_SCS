"""Usuários do painel. No modo real ficam na coleção `usuarios` do MongoDB."""
from datetime import datetime, timezone

from pymongo.errors import PyMongoError

from backend.config.database import DataUnavailable, connect
from backend.services.auth import hash_password


class MongoUsers:
    def __init__(self, settings, client=None):
        self.settings = settings
        self.client = client

    @property
    def collection(self):
        if self.client is None:
            self.client = connect(self.settings)
        return self.client[self.settings.database]["usuarios"]

    def find(self, username):
        try:
            return self.collection.find_one({"usuario": username.lower(), "ativo": True}, {"_id": 0})
        except PyMongoError:
            raise DataUnavailable("Não foi possível consultar os usuários. Verifique o acesso ao MongoDB.") from None

    def save(self, username, name, password, profile="consulta"):
        """Cria ou atualiza um usuário. Usado só pela ferramenta criar_usuario."""
        user = {"usuario": username.lower(), "nome": name, "perfil": profile, "ativo": True,
                "senha": hash_password(password), "atualizado_em": datetime.now(timezone.utc)}
        self.collection.create_index("usuario", unique=True)
        self.collection.update_one({"usuario": user["usuario"]}, {"$set": user}, upsert=True)
        return user

    def close(self):
        if self.client is not None:
            self.client.close()


class DemoUsers:
    """Um único usuário de demonstração, definido na configuração."""

    def __init__(self, settings):
        self.user = {"usuario": settings.demo_user.lower(), "nome": "Usuário de demonstração",
                     "perfil": "consulta", "ativo": True, "senha": hash_password(settings.demo_password)}

    def find(self, username):
        return self.user if username.lower() == self.user["usuario"] else None

    def close(self):
        pass
