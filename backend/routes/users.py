"""Cadastro de usuários do painel. Só o perfil admin acessa."""
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field

from backend.repositories.users import FixedUser, UserExists

Perfil = Literal["consulta", "admin"]
LOGIN = r"^[a-zA-Z0-9._-]{3,40}$"


class NewUser(BaseModel):
    model_config = ConfigDict(extra="forbid")
    usuario: str = Field(pattern=LOGIN)
    nome: str = Field(min_length=2, max_length=80)
    senha: str = Field(min_length=8, max_length=200)
    perfil: Perfil = "consulta"


class UserChanges(BaseModel):
    model_config = ConfigDict(extra="forbid")
    nome: str | None = Field(default=None, min_length=2, max_length=80)
    senha: str | None = Field(default=None, min_length=8, max_length=200)
    perfil: Perfil | None = None
    ativo: bool | None = None


def create_users_router(users, require_user):
    def require_admin(user=Depends(require_user)):
        if user.get("perfil") != "admin":
            raise HTTPException(status_code=403, detail="Apenas administradores podem gerenciar usuários.")
        return user

    router = APIRouter(prefix="/api/usuarios", tags=["usuarios"], dependencies=[Depends(require_admin)])

    @router.get("")
    def list_users():
        return {"usuarios": users.list()}

    @router.post("", status_code=201)
    def create_user(body: NewUser):
        try:
            users.create(body.usuario, body.nome.strip(), body.senha, body.perfil)
        except UserExists:
            raise HTTPException(status_code=409, detail="Já existe um usuário com esse login.") from None
        return {"usuario": body.usuario.lower()}

    @router.put("/{username}")
    def update_user(username: str, body: UserChanges, admin=Depends(require_admin)):
        # O administrador não pode tirar o próprio acesso e ficar trancado para fora.
        if username.lower() == admin["sub"] and (body.ativo is False or body.perfil == "consulta"):
            raise HTTPException(status_code=400, detail="Você não pode desativar nem rebaixar o seu próprio usuário.")
        try:
            found = users.update(username, name=body.nome.strip() if body.nome else None, profile=body.perfil,
                                 active=body.ativo, password=body.senha)
        except FixedUser:
            raise HTTPException(status_code=400, detail="O administrador inicial só é alterado na configuração "
                                                        "do servidor (backend/.env).") from None
        if not found:
            raise HTTPException(status_code=404, detail="Usuário não encontrado.")
        return {"usuario": username.lower()}

    return router
