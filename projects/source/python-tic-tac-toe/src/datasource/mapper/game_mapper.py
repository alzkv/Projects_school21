try:  # Works both with ``PYTHONPATH=src`` and as the ``src`` package.
    from domain.model.current_game import CurrentGame
    from domain.model.game_board import GameBoard
    from datasource.model.current_game import CurrentGameData
    from datasource.model.game_board import GameBoardData
except ImportError:
    from ...domain.model.current_game import CurrentGame
    from ..model.current_game import CurrentGameData
    from ..model.game_board import GameBoardData
    from ...domain.model.game_board import GameBoard


def to_data(game: CurrentGame) -> CurrentGameData:
    return CurrentGameData(game.uuid, GameBoardData([row[:] for row in game.game_board.field]))


def to_domain(game: CurrentGameData) -> CurrentGame:
    return CurrentGame(game.uuid, GameBoard([row[:] for row in game.game_board.field]))
