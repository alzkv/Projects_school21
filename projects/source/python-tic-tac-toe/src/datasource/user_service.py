from __future__ import annotations

from uuid import UUID, uuid4
from werkzeug.security import check_password_hash, generate_password_hash
from sqlalchemy import select
from .database import SessionLocal
from .model.db_models import UserModel


class UserService:
    def register(self, login: str, password: str) -> bool:
        if not login or not password:
            raise ValueError("login and password are required")
        with SessionLocal() as session:
            if session.scalar(select(UserModel).where(UserModel.login == login)):
                return False
            session.add(UserModel(uuid=uuid4(), login=login,
                                  password_hash=generate_password_hash(password)))
            session.commit()
        return True

    def authenticate(self, login: str, password: str) -> UUID | None:
        with SessionLocal() as session:
            user = session.scalar(select(UserModel).where(UserModel.login == login))
            if user and check_password_hash(user.password_hash, password):
                return user.uuid
        return None

    def get(self, user_uuid: UUID) -> dict | None:
        with SessionLocal() as session:
            user = session.get(UserModel, user_uuid)
            return {"uuid": str(user.uuid), "login": user.login} if user else None
