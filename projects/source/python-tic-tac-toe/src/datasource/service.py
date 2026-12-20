from __future__ import annotations

from uuid import UUID
try:
    from domain.model.current_game import GameState, GameType
except ImportError:
    from ..domain.model.current_game import GameState, GameType

try:
    from domain.model.current_game import CurrentGame
    from domain.service.game_service import GameService
    from datasource.repository.game_repository import GameRepository
except ImportError:
    from ..domain.model.current_game import CurrentGame
    from ..domain.service.game_service import GameService
    from .repository.game_repository import GameRepository


class GameApplicationService:
    """Coordinates validation, persistence, and the domain computer move."""

    def __init__(self, repository: GameRepository, game_service: GameService) -> None:
        self.repository = repository
        self.game_service = game_service

    def create_game(self, owner_uuid: UUID | None = None,
                    game_type: GameType = GameType.COMPUTER) -> CurrentGame:
        game = CurrentGame.new(owner_uuid, game_type)
        self.repository.save(game)
        return game

    def play(self, game: CurrentGame, player_uuid: UUID | None = None) -> CurrentGame:
        previous = self.repository.get(game.uuid)
        if previous is None:
            raise LookupError("game not found")
        self.game_service.validate_game(previous, game)
        # The HTTP request contains only UUID and board. Restore the persisted
        # game metadata before creating the next state.
        game.owner_uuid = previous.owner_uuid
        game.opponent_uuid = previous.opponent_uuid
        game.game_type = previous.game_type
        game.player_symbol = previous.player_symbol
        game.opponent_symbol = previous.opponent_symbol
        game.current_player = previous.current_player
        game.state = previous.state
        if game.game_type == GameType.COMPUTER and game.owner_uuid is None:
            game.owner_uuid = player_uuid
            game.current_player = player_uuid
        if previous.game_type == GameType.PLAYER and previous.current_player != player_uuid:
            raise ValueError("it is not this player's turn")
        result = self.game_service.get_next_move(game)
        cells = [cell for row in result.game_board.field for cell in row]
        winner = self._winner(cells)
        if winner:
            result.state = GameState.WON
            result.winner_uuid = (result.owner_uuid if winner == result.player_symbol
                                  else result.opponent_uuid)
        elif all(cell != 0 for cell in cells):
            result.state = GameState.DRAW
        if previous.game_type == GameType.PLAYER:
            result.current_player = (previous.opponent_uuid if player_uuid == previous.owner_uuid
                                     else previous.owner_uuid)
            result.state = GameState.PLAYER_TURN
            if result.current_player is None:
                result.state = GameState.WAITING
        self.repository.save(result)
        return result

    def get(self, game_uuid: UUID) -> CurrentGame | None:
        return self.repository.get(game_uuid)

    def available(self) -> list[CurrentGame]:
        return self.repository.list_available()

    def join(self, game_uuid: UUID, player_uuid: UUID) -> CurrentGame:
        game = self.repository.get(game_uuid)
        if game is None:
            raise LookupError("game not found")
        if game.game_type != GameType.PLAYER or game.opponent_uuid:
            raise ValueError("game is not available")
        if game.owner_uuid == player_uuid:
            raise ValueError("owner cannot join own game")
        game.opponent_uuid = player_uuid
        game.state = GameState.PLAYER_TURN
        game.current_player = game.owner_uuid
        self.repository.save(game)
        return game

    @staticmethod
    def _winner(cells: list[int]) -> int:
        for a, b, c in ((0, 1, 2), (3, 4, 5), (6, 7, 8),
                        (0, 3, 6), (1, 4, 7), (2, 5, 8),
                        (0, 4, 8), (2, 4, 6)):
            if cells[a] and cells[a] == cells[b] == cells[c]:
                return cells[a]
        return 0
