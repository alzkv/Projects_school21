from __future__ import annotations

from uuid import UUID

try:
    from domain.model.current_game import CurrentGame
    from datasource.mapper.game_mapper import to_data, to_domain
except ImportError:
    from ...domain.model.current_game import CurrentGame
    from ..mapper.game_mapper import to_data, to_domain
from ..database import SessionLocal
from ..model.db_models import GameModel


class GameRepository:
    def __init__(self, storage=None) -> None:
        self.storage = storage

    def save(self, game: CurrentGame) -> None:
        with SessionLocal() as session:
            data = to_data(game)
            row = session.get(GameModel, game.uuid) or GameModel(uuid=game.uuid)
            row.board = repr(data.game_board.field)
            row.owner_uuid, row.opponent_uuid = game.owner_uuid, game.opponent_uuid
            row.game_type, row.player_symbol = game.game_type.value, game.player_symbol
            row.opponent_symbol, row.state = game.opponent_symbol, game.state.value
            row.current_player, row.winner_uuid = game.current_player, game.winner_uuid
            session.add(row)
            session.commit()

    def save_current_game(self, game: CurrentGame) -> None:
        self.save(game)

    def get(self, game_uuid: UUID) -> CurrentGame | None:
        with SessionLocal() as session:
            row = session.get(GameModel, game_uuid)
            if row is None:
                return None
            from ast import literal_eval
            from domain.model.game_board import GameBoard
            from domain.model.current_game import GameState, GameType, CurrentGame
            return CurrentGame(row.uuid, GameBoard(literal_eval(row.board)),
                row.owner_uuid, row.opponent_uuid, GameType(row.game_type),
                row.player_symbol, row.opponent_symbol, GameState(row.state),
                row.current_player, row.winner_uuid)

    def get_by_uuid(self, game_uuid: UUID) -> CurrentGame | None:
        return self.get(game_uuid)

    def get_current_game(self, game_uuid: UUID) -> CurrentGame | None:
        return self.get(game_uuid)

    def list_available(self) -> list[CurrentGame]:
        with SessionLocal() as session:
            rows = session.query(GameModel).filter(GameModel.state == "waiting").all()
            return [self.get(row.uuid) for row in rows]
