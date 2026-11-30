"""Login e verificação de sessão."""
from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, ConfigDict, Field

from backend.services.auth import LoginAttempts, create_token, read_token, verify_password

SESSAO_INVALIDA = "Sessão expirada ou inválida. Entre novamente."


class LoginRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    usuario: str = Field(min_length=1, max_length=60)
    senha: str = Field(min_length=1, max_length=200)


def bearer_token(request: Request):
    header = request.headers.get("Authorization", "")
    return header[7:].strip() if header.lower().startswith("bearer ") else ""


def create_auth(settings, users):
    """Devolve o roteador de /api/auth e a dependência que exige usuário logado."""
    router = APIRouter(prefix="/api/auth", tags=["auth"])
    attempts = LoginAttempts()

    def require_user(request: Request):
        payload = read_token(settings, bearer_token(request))
        if payload is None:
            raise HTTPException(status_code=401, detail=SESSAO_INVALIDA)
        return payload

    @router.post("/login")
    def login(body: LoginRequest, request: Request):
        key = (body.usuario.lower(), request.client.host if request.client else "")
        if attempts.blocked(key):
            raise HTTPException(status_code=429, detail="Muitas tentativas. Aguarde alguns minutos e tente de novo.")
        user = users.find(body.usuario)
        if user is None or not verify_password(body.senha, user.get("senha", "")):
            attempts.fail(key)
            raise HTTPException(status_code=401, detail="Usuário ou senha incorretos.")
        attempts.clear(key)
        token, expires = create_token(settings, user)
        return {"token": token, "expira_em": expires.isoformat(), "usuario": user["usuario"],
                "nome": user.get("nome", user["usuario"]), "perfil": user.get("perfil", "consulta")}

    @router.get("/eu")
    def me(user=Depends(require_user)):
        return {"usuario": user["sub"], "nome": user["nome"], "perfil": user["perfil"]}

    return router, require_user
