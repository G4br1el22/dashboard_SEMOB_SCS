"""Usuários do painel. No modo real ficam na coleção `usuarios` do MongoDB."""
from datetime import datetime, timezone

from pymongo.errors import DuplicateKeyError, PyMongoError

from backend.config.database import DataUnavailable, connect
from backend.services.auth import hash_password

PERFIS = ("consulta", "admin")
SEM_ACESSO = "Não foi possível acessar os usuários. Verifique a conexão e a permissão no MongoDB."


class UserExists(Exception):
    pass


class FixedUser(Exception):
    """Tentativa de alterar o administrador inicial, que só muda na configuração do servidor."""


def new_user(username, name, password, profile):
    return {"usuario": username.lower(), "nome": name, "perfil": profile, "ativo": True,
            "senha": hash_password(password), "atualizado_em": datetime.now(timezone.utc)}


def changes(name=None, profile=None, active=None, password=None):
    """Monta só os campos que foram informados na edição."""
    fields = {"atualizado_em": datetime.now(timezone.utc)}
    if name is not None:
        fields["nome"] = name
    if profile is not None:
        fields["perfil"] = profile
    if active is not None:
        fields["ativo"] = active
    if password is not None:
        fields["senha"] = hash_password(password)
    return fields


class MongoUsers:
    def __init__(self, settings, client=None):
        self.settings = settings
        self.client = client
        # Usuários definidos no backend/.env: o administrador inicial e, se
        # configurado, um usuário de consulta. Não ficam no banco.
        self.fixed = {}
        for login, password, name, profile in [
                (settings.admin_user, settings.admin_password, "Administrador", "admin"),
                (settings.viewer_user, settings.viewer_password, "Consulta", "consulta")]:
            if login and password:
                self.fixed[login.lower()] = new_user(login, name, password, profile)

    def is_fixed(self, username):
        return username.lower() in self.fixed

    @property
    def collection(self):
        if self.client is None:
            self.client = connect(self.settings)
        return self.client[self.settings.database]["usuarios"]

    def find(self, username):
        """Usuário ativo com esse login, ou None. Usado no login."""
        if self.is_fixed(username):
            return self.fixed[username.lower()]
        try:
            return self.collection.find_one({"usuario": username.lower(), "ativo": True}, {"_id": 0})
        except PyMongoError:
            raise DataUnavailable(SEM_ACESSO) from None

    def list(self):
        first = [{"usuario": u["usuario"], "nome": u["nome"], "perfil": u["perfil"], "ativo": True, "fixo": True}
                 for u in self.fixed.values()]
        try:
            return first + list(self.collection.find({}, {"_id": 0, "senha": 0}).sort("usuario", 1))
        except PyMongoError:
            raise DataUnavailable(SEM_ACESSO) from None

    def create(self, username, name, password, profile="consulta"):
        if self.is_fixed(username):
            raise UserExists()
        try:
            self.collection.create_index("usuario", unique=True)
            self.collection.insert_one(new_user(username, name, password, profile))
        except DuplicateKeyError:
            raise UserExists() from None
        except PyMongoError:
            raise DataUnavailable(SEM_ACESSO) from None

    def update(self, username, **fields):
        """Devolve False quando o usuário não existe."""
        if self.is_fixed(username):
            raise FixedUser()
        try:
            result = self.collection.update_one({"usuario": username.lower()}, {"$set": changes(**fields)})
            return result.matched_count == 1
        except PyMongoError:
            raise DataUnavailable(SEM_ACESSO) from None

    def save(self, username, name, password, profile="consulta"):
        """Cria ou substitui. Usado pela ferramenta criar_usuario para o primeiro administrador."""
        user = new_user(username, name, password, profile)
        self.collection.create_index("usuario", unique=True)
        self.collection.update_one({"usuario": user["usuario"]}, {"$set": user}, upsert=True)
        return user

    def close(self):
        if self.client is not None:
            self.client.close()


class DemoUsers:
    """Usuários em memória para o modo demonstração. Começa com um administrador."""

    def __init__(self, settings):
        admin = new_user(settings.demo_user, "Usuário de demonstração", settings.demo_password, "admin")
        self.users = {admin["usuario"]: admin}

    def find(self, username):
        user = self.users.get(username.lower())
        return user if user and user["ativo"] else None

    def list(self):
        return [{k: v for k, v in user.items() if k != "senha"} for _, user in sorted(self.users.items())]

    def create(self, username, name, password, profile="consulta"):
        if username.lower() in self.users:
            raise UserExists()
        self.users[username.lower()] = new_user(username, name, password, profile)

    def update(self, username, **fields):
        user = self.users.get(username.lower())
        if user is None:
            return False
        user.update(changes(**fields))
        return True

    def close(self):
        pass
