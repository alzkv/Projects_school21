from __future__ import annotations
import base64
from uuid import UUID
from flask import Flask, jsonify, request, g
try:
    from datasource.service import GameApplicationService
    from datasource.user_service import UserService
    from domain.model.current_game import GameType
    from web.mapper.game_mapper import from_request, request_from_json, to_response
except ImportError:
    from ...datasource.service import GameApplicationService
    from ...datasource.user_service import UserService
    from ...domain.model.current_game import GameType
    from ..mapper.game_mapper import from_request, request_from_json, to_response


def create_app(application_service: GameApplicationService,
               user_service: UserService | None = None) -> Flask:
    app = Flask(__name__)
    user_service = user_service or UserService()
    auth_challenge = {"WWW-Authenticate": 'Basic realm="Tic-Tac-Toe"'}

    @app.before_request
    def authenticate():
        if request.path in ("/auth/signup", "/auth/login", "/signup", "/login"):
            return None
        raw = request.headers.get("Authorization", "")
        if not raw.startswith("Basic "):
            return jsonify({"error": "Unauthorized"}), 401, auth_challenge
        try:
            login, password = base64.b64decode(raw[6:]).decode().split(":", 1)
        except (ValueError, UnicodeDecodeError, base64.binascii.Error):
            return jsonify({"error": "Unauthorized"}), 401
        g.user_uuid = user_service.authenticate(login, password)
        if g.user_uuid is None:
            return jsonify({"error": "Unauthorized"}), 401, auth_challenge

    def game_dict(game):
        result = to_response(game).to_dict()
        result.update({"state": game.state.value, "game_type": game.game_type.value,
                       "owner_uuid": str(game.owner_uuid) if game.owner_uuid else None,
                       "opponent_uuid": str(game.opponent_uuid) if game.opponent_uuid else None,
                       "current_player": str(game.current_player) if game.current_player else None})
        return result

    @app.post("/auth/signup")
    @app.post("/signup")
    def signup():
        data = request.get_json(silent=True) or {}
        try:
            ok = user_service.register(data.get("login", ""), data.get("password", ""))
        except ValueError as error:
            return jsonify({"error": str(error)}), 400
        return jsonify({"success": ok}), 201 if ok else 409

    @app.post("/auth/login")
    @app.post("/login")
    def login():
        raw = request.headers.get("Authorization", "")
        try:
            login_name, password = base64.b64decode(raw[6:]).decode().split(":", 1)
            user_uuid = user_service.authenticate(login_name, password)
        except (ValueError, UnicodeDecodeError, base64.binascii.Error):
            user_uuid = None
        return (jsonify({"uuid": str(user_uuid)}), 200) if user_uuid else (jsonify({"error": "Unauthorized"}), 401)

    @app.get("/user/<user_uuid>")
    def get_user(user_uuid):
        result = user_service.get(UUID(user_uuid))
        return (jsonify(result), 200) if result else (jsonify({"error": "user not found"}), 404)

    @app.post("/games")
    @app.post("/game")
    def create_game():
        kind = (request.get_json(silent=True) or {}).get("type", "computer")
        game = application_service.create_game(g.user_uuid, GameType(kind))
        return jsonify(game_dict(game)), 201

    @app.get("/games")
    def available_games():
        return jsonify([game_dict(game) for game in application_service.available()]), 200

    @app.post("/games/<game_uuid>/join")
    def join_game(game_uuid):
        try:
            game = application_service.join(UUID(game_uuid), g.user_uuid)
            return jsonify(game_dict(game)), 200
        except (ValueError, LookupError) as error:
            return jsonify({"error": str(error)}), 400

    @app.get("/game/<game_uuid>")
    def get_game(game_uuid):
        game = application_service.get(UUID(game_uuid))
        return (jsonify(game_dict(game)), 200) if game else (jsonify({"error": "game not found"}), 404)

    @app.post("/game/<game_uuid>")
    def play_game(game_uuid):
        try:
            parsed_uuid = UUID(game_uuid)
            game_request = request_from_json(parsed_uuid, request.get_json(silent=True))
            game = application_service.play(from_request(game_request), g.user_uuid)
            return jsonify(game_dict(game)), 200
        except ValueError as error:
            return jsonify({"error": str(error)}), 400
        except LookupError as error:
            return jsonify({"error": str(error)}), 404

    return app
