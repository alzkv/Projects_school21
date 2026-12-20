from dataclasses import dataclass
from uuid import UUID

from .game_board import GameBoardData


@dataclass
class CurrentGameData:
    uuid: UUID
    game_board: GameBoardData
