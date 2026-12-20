from __future__ import annotations

from uuid import UUID

try:
    from domain.model.current_game import CurrentGame
    from domain.model.game_board import GameBoard
except ImportError:
    from ...domain.model.current_game import CurrentGame
    from ...domain.model.game_board import GameBoard
from ..model.current_game import CurrentGameRequest, CurrentGameResponse


def from_request(request: CurrentGameRequest) -> CurrentGame:
    return CurrentGame(request.uuid, GameBoard(request.field))


def to_response(game: CurrentGame) -> CurrentGameResponse:
    return CurrentGameResponse(game.uuid, [row[:] for row in game.game_board.field])


def request_from_json(uuid: UUID, payload: dict) -> CurrentGameRequest:
    if not isinstance(payload, dict):
        raise ValueError("request body must be a JSON object")
    field = payload.get("field", payload.get("board", payload.get("game_board")))
    if field is None and isinstance(payload.get("game"), dict):
        nested = payload["game"]
        field = nested.get("field", nested.get("board", nested.get("game_board")))
    if field is None:
        raise ValueError("request body must contain 'field'")
    return CurrentGameRequest(uuid, field)
