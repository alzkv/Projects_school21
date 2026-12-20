from __future__ import annotations

try:
    from datasource.repository.game_repository import GameRepository
    from datasource.repository.storage import GameStorage
    from datasource.service import GameApplicationService
    from domain.service.minimax_game_service import MinimaxGameService
    from datasource.database import init_db
    from datasource.user_service import UserService
except ImportError:
    from ..datasource.repository.game_repository import GameRepository
    from ..datasource.repository.storage import GameStorage
    from ..datasource.service import GameApplicationService
    from ..domain.service.minimax_game_service import MinimaxGameService
    from ..datasource.database import init_db
    from ..datasource.user_service import UserService


class Container:
    """Composition root. Storage is shared by every resolved dependency."""

    def __init__(self) -> None:
        init_db()
        self._storage = None
        self._repository = GameRepository()
        self._domain_service = MinimaxGameService()
        self._game_service = GameApplicationService(self._repository, self._domain_service)
        self._user_service = UserService()

    @property
    def storage(self) -> GameStorage:
        return self._storage

    @property
    def repository(self) -> GameRepository:
        return self._repository

    @property
    def service(self) -> GameApplicationService:
        return self._game_service

    @property
    def game_service(self) -> GameApplicationService:
        return self._game_service

    @property
    def user_service(self) -> UserService:
        return self._user_service
