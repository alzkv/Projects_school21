from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum
from typing import Optional
from uuid import UUID, uuid4

from .game_board import GameBoard


@dataclass
class GameState(str, Enum):
    WAITING = "waiting"
    PLAYER_TURN = "player_turn"
    DRAW = "draw"
    WON = "won"


class GameType(str, Enum):
    COMPUTER = "computer"
    PLAYER = "player"


@dataclass
class CurrentGame:
    uuid: UUID
    game_board: GameBoard
    owner_uuid: Optional[UUID] = None
    opponent_uuid: Optional[UUID] = None
    game_type: GameType = field(default_factory=lambda: GameType.COMPUTER)
    player_symbol: int = GameBoard.USER
    opponent_symbol: int = GameBoard.COMPUTER
    state: GameState = field(default_factory=lambda: GameState.PLAYER_TURN)
    current_player: Optional[UUID] = None
    winner_uuid: Optional[UUID] = None

    @property
    def id(self) -> UUID:
        return self.uuid

    @property
    def board(self) -> GameBoard:
        return self.game_board

    @property
    def game_field(self) -> GameBoard:
        return self.game_board

    @classmethod
    def new(cls, owner_uuid: Optional[UUID] = None,
            game_type: GameType = GameType.COMPUTER) -> "CurrentGame":
        state = GameState.WAITING if game_type == GameType.PLAYER else GameState.PLAYER_TURN
        return cls(uuid4(), GameBoard.empty(), owner_uuid=owner_uuid,
                   game_type=game_type, state=state, current_player=owner_uuid)
