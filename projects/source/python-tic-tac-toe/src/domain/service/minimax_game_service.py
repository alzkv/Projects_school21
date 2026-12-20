from __future__ import annotations

from ..model.current_game import CurrentGame, GameType
from ..model.game_board import GameBoard
from .game_service import GameService


class MinimaxGameService(GameService):
    """Deterministic perfect-play computer for a 3x3 board."""

    _WINNING_LINES = ((0, 1, 2), (3, 4, 5), (6, 7, 8),
                      (0, 3, 6), (1, 4, 7), (2, 5, 8),
                      (0, 4, 8), (2, 4, 6))

    def get_next_move(self, game: CurrentGame) -> CurrentGame:
        board = game.game_board.copy()
        if self.is_game_over(game) or game.game_type == GameType.PLAYER:
            return game
        cells = self._flatten(board)
        move = self._best_move(cells)
        if move is not None:
            cells[move] = GameBoard.COMPUTER
        return CurrentGame(game.uuid, GameBoard([cells[i:i + 3] for i in range(0, 9, 3)]),
                           game.owner_uuid, game.opponent_uuid, game.game_type,
                           game.player_symbol, game.opponent_symbol, game.state,
                           game.current_player, game.winner_uuid)

    def validate_game(self, previous: CurrentGame, updated: CurrentGame) -> None:
        if previous.uuid != updated.uuid:
            raise ValueError("game UUID cannot be changed")
        old = self._flatten(previous.game_board)
        new = self._flatten(updated.game_board)
        if any(before != 0 and before != after for before, after in zip(old, new)):
            raise ValueError("previous moves cannot be changed")
        if sum(value == GameBoard.USER for value in new) != sum(value == GameBoard.USER for value in old) + 1:
            raise ValueError("the update must contain exactly one new user move")
        if any(before != after and after != GameBoard.USER for before, after in zip(old, new)):
            raise ValueError("only a user move may be added")
        if self._winner(old):
            raise ValueError("game is already over")

    def is_game_over(self, game: CurrentGame) -> bool:
        cells = self._flatten(game.game_board)
        return bool(self._winner(cells) or all(cell != GameBoard.EMPTY for cell in cells))

    def _best_move(self, cells: list[int]) -> int | None:
        best_score, best_index = -2, None
        # Prefer the centre, then corners, for stable and natural play when
        # several moves have the same minimax score.
        order = (4, 0, 2, 6, 8, 1, 3, 5, 7)
        for index in order:
            value = cells[index]
            if value == GameBoard.EMPTY:
                cells[index] = GameBoard.COMPUTER
                score = self._minimax(cells, False)
                cells[index] = GameBoard.EMPTY
                if score > best_score:
                    best_score, best_index = score, index
        return best_index

    def _minimax(self, cells: list[int], maximizing: bool) -> int:
        winner = self._winner(cells)
        if winner == GameBoard.COMPUTER:
            return 1
        if winner == GameBoard.USER:
            return -1
        if all(cell != GameBoard.EMPTY for cell in cells):
            return 0
        scores = []
        for index, value in enumerate(cells):
            if value == GameBoard.EMPTY:
                cells[index] = GameBoard.COMPUTER if maximizing else GameBoard.USER
                scores.append(self._minimax(cells, not maximizing))
                cells[index] = GameBoard.EMPTY
        return max(scores) if maximizing else min(scores)

    def _winner(self, cells: list[int]) -> int:
        for a, b, c in self._WINNING_LINES:
            if cells[a] and cells[a] == cells[b] == cells[c]:
                return cells[a]
        return 0

    @staticmethod
    def _flatten(board: GameBoard) -> list[int]:
        return [cell for row in board.field for cell in row]
