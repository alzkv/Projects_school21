from __future__ import annotations

from abc import ABC, abstractmethod

from ..model.current_game import CurrentGame


class GameService(ABC):
    @abstractmethod
    def get_next_move(self, game: CurrentGame) -> CurrentGame:
        raise NotImplementedError

    def next_move(self, game: CurrentGame) -> CurrentGame:
        return self.get_next_move(game)

    @abstractmethod
    def validate_game(self, previous: CurrentGame, updated: CurrentGame) -> None:
        raise NotImplementedError

    @abstractmethod
    def is_game_over(self, game: CurrentGame) -> bool:
        raise NotImplementedError
