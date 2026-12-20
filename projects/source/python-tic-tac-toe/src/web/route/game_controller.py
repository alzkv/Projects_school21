from __future__ import annotations

from uuid import UUID

from .advanced_controller import create_app
"""Backward-compatible import facade."""

try:
    from datasource.service import GameApplicationService
except ImportError:
    from ...datasource.service import GameApplicationService
from ..mapper.game_mapper import from_request, request_from_json, to_response


def _legacy_create_app(application_service: GameApplicationService) -> Flask:
    app = Flask(__name__)

    @app.post("/game/<game_uuid>")
    def play_game(game_uuid: str):
        try:
            parsed_uuid = UUID(game_uuid)
            payload = request.get_json(silent=True)
            game_request = request_from_json(parsed_uuid, payload)
            game = application_service.play(from_request(game_request))
            return jsonify(to_response(game).to_dict()), 200
        except ValueError as error:
            return jsonify({"error": str(error)}), 400
        except LookupError as error:
            return jsonify({"error": str(error)}), 404

    return app
