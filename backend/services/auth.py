"""Senhas e tokens de acesso."""
from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import secrets

import jwt

ITERACOES = 240_000


def hash_password(password, salt=None):
    """PBKDF2-SHA256 com sal aleatório. Formato salvo: pbkdf2$iteracoes$sal$hash."""
    salt = salt or secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), bytes.fromhex(salt), ITERACOES)
    return f"pbkdf2${ITERACOES}${salt}${digest.hex()}"


def verify_password(password, stored):
    try:
        _, iterations, salt, expected = stored.split("$")
        digest = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), bytes.fromhex(salt), int(iterations))
    except (ValueError, AttributeError):
        return False
    return hmac.compare_digest(digest.hex(), expected)


def create_token(settings, user, kind="acesso", minutes=None, extra=None):
    now = datetime.now(timezone.utc)
    expires = now + (timedelta(minutes=minutes) if minutes else timedelta(hours=settings.token_hours))
    payload = {"sub": user["usuario"], "nome": user.get("nome", user["usuario"]),
               "perfil": user.get("perfil", "consulta"), "tipo": kind, "iat": now, "exp": expires}
    payload.update(extra or {})
    return jwt.encode(payload, settings.secret, algorithm="HS256"), expires


def read_token(settings, token, kind="acesso"):
    """Devolve os dados do token ou None quando ele é inválido, expirou ou é de outro tipo."""
    try:
        payload = jwt.decode(token, settings.secret, algorithms=["HS256"])
    except jwt.PyJWTError:
        return None
    return payload if payload.get("tipo") == kind else None


class LoginAttempts:
    """Bloqueia temporariamente quem erra a senha muitas vezes seguidas."""

    def __init__(self, limit=5, window_minutes=5):
        self.limit = limit
        self.window = timedelta(minutes=window_minutes)
        self.failures = {}

    def blocked(self, key):
        now = datetime.now(timezone.utc)
        recent = [t for t in self.failures.get(key, []) if now - t < self.window]
        self.failures[key] = recent
        return len(recent) >= self.limit

    def fail(self, key):
        self.failures.setdefault(key, []).append(datetime.now(timezone.utc))

    def clear(self, key):
        self.failures.pop(key, None)
