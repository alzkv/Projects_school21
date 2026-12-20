from __future__ import annotations

from uuid import UUID
from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column
from ..database import Base


class UserModel(Base):
    __tablename__ = "users"
    uuid: Mapped[UUID] = mapped_column(primary_key=True)
    login: Mapped[str] = mapped_column(String(64), unique=True, index=True)
    password_hash: Mapped[str] = mapped_column(String(255))


class GameModel(Base):
    __tablename__ = "games"
    uuid: Mapped[UUID] = mapped_column(primary_key=True)
    board: Mapped[str] = mapped_column(String(64))
    owner_uuid: Mapped[UUID | None] = mapped_column(nullable=True)
    opponent_uuid: Mapped[UUID | None] = mapped_column(nullable=True)
    game_type: Mapped[str] = mapped_column(String(16), default="computer")
    player_symbol: Mapped[int] = mapped_column(default=1)
    opponent_symbol: Mapped[int] = mapped_column(default=2)
    state: Mapped[str] = mapped_column(String(16), default="player_turn")
    current_player: Mapped[UUID | None] = mapped_column(nullable=True)
    winner_uuid: Mapped[UUID | None] = mapped_column(nullable=True)
