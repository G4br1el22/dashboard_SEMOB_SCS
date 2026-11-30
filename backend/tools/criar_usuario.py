"""Cria ou atualiza um usuário do painel no MongoDB.

Serve para criar o primeiro administrador. Depois disso os outros usuários
são cadastrados pela tela "Usuários" do próprio painel.

Uso, na raiz do projeto:
    python -m backend.tools.criar_usuario maria "Maria Silva" --perfil admin

A senha é pedida no terminal e não aparece na tela. Precisa de uma conexão
com permissão de escrita na coleção `usuarios` (variável MONGODB_URI_ADMIN,
ou a MONGODB_URI normal se ela puder escrever).
"""
import argparse
from dataclasses import replace
from getpass import getpass
import os

from backend.config.database import Settings
from backend.repositories.users import MongoUsers


def main():
    parser = argparse.ArgumentParser(description="Cria ou atualiza um usuário do painel SEMOB.")
    parser.add_argument("usuario")
    parser.add_argument("nome")
    parser.add_argument("--perfil", default="consulta", choices=["consulta", "admin"])
    args = parser.parse_args()

    password = getpass("Senha: ")
    if len(password) < 8:
        raise SystemExit("A senha precisa ter pelo menos 8 caracteres.")
    if password != getpass("Repita a senha: "):
        raise SystemExit("As senhas não conferem.")

    settings = Settings.load()
    admin_uri = os.getenv("MONGODB_URI_ADMIN", "")
    if admin_uri:
        settings = replace(settings, uri=admin_uri)
    users = MongoUsers(settings)
    try:
        users.save(args.usuario, args.nome, password, args.perfil)
    finally:
        users.close()
    print(f"Usuário {args.usuario.lower()} salvo com perfil {args.perfil}.")


if __name__ == "__main__":
    main()
