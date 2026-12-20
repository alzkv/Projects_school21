"""Interactive terminal client for the local tic-tac-toe API."""
from __future__ import annotations

import base64
import json
import urllib.error
import urllib.request


BASE_URL = "http://127.0.0.1:5000"
LOGIN = "alice"
PASSWORD = "1234"


def api_request(method: str, path: str, payload: dict | None = None) -> dict:
    token = base64.b64encode(f"{LOGIN}:{PASSWORD}".encode()).decode()
    request = urllib.request.Request(
        BASE_URL + path,
        data=json.dumps(payload).encode() if payload is not None else None,
        headers={
            "Authorization": f"Basic {token}",
            "Content-Type": "application/json",
        },
        method=method,
    )
    with urllib.request.urlopen(request) as response:
        return json.load(response)


def print_board(field: list[list[int]]) -> None:
    symbols = {0: " ", 1: "X", 2: "O"}
    print("\n-------------")
    for row in field:
        print("| " + " | ".join(symbols[cell] for cell in row) + " |")
        print("-------------")


def main() -> None:
    game = api_request("POST", "/games", {"type": "computer"})
    game_uuid = game["uuid"]
    print(f"Новая игра: {game_uuid}")
    print("Клетки нумеруются так: 1 2 3 / 4 5 6 / 7 8 9")

    while game["state"] == "player_turn":
        print_board(game["field"])
        move = input("Твой ход (1-9, q — выход): ").strip().lower()
        if move == "q":
            return
        if not move.isdigit() or not 1 <= int(move) <= 9:
            print("Нужно ввести число от 1 до 9.")
            continue

        row, column = divmod(int(move) - 1, 3)
        if game["field"][row][column] != 0:
            print("Эта клетка уже занята.")
            continue

        field = [line[:] for line in game["field"]]
        field[row][column] = 1
        try:
            game = api_request("POST", f"/game/{game_uuid}", {
                "uuid": game_uuid,
                "field": field,
            })
        except urllib.error.HTTPError as error:
            print("Ошибка сервера:", error.read().decode())

    print_board(game["field"])
    print("Результат:", game["state"])


if __name__ == "__main__":
    main()
