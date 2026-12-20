from __future__ import annotations

from threading import RLock
from uuid import UUID

from ..model.current_game import CurrentGameData


class GameStorage:
    """Thread-safe in-memory storage."""

    def __init__(self) -> None:
        self._games: dict[UUID, CurrentGameData] = {}
        self._lock = RLock()

    def save(self, game: CurrentGameData) -> None:
        with self._lock:
            self._games[game.uuid] = game

    def save_game(self, game: CurrentGameData) -> None:
        self.save(game)

    def get(self, game_uuid: UUID) -> CurrentGameData | None:
        with self._lock:
            game = self._games.get(game_uuid)
            if game is None:
                return None
            return CurrentGameData(game.uuid, type(game.game_board)([row[:] for row in game.game_board.field]))

    def get_game(self, game_uuid: UUID) -> CurrentGameData | None:
        return self.get(game_uuid)

    def clear(self) -> None:
        with self._lock:
            self._games.clear()


class InMemoryGameStorage(GameStorage):
    pass
