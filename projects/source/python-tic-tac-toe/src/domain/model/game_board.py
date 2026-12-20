from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable, List


@dataclass
class GameBoard:
    """A 3x3 board: 0 is empty, 1 is the user, and 2 is the computer."""

    field: List[List[int]]

    SIZE = 3
    EMPTY = 0
    USER = 1
    COMPUTER = 2

    def __post_init__(self) -> None:
        self.field = [list(row) for row in self.field]
        if len(self.field) != self.SIZE or any(len(row) != self.SIZE for row in self.field):
            raise ValueError("game board must be a 3x3 matrix")
        if any(type(cell) is not int or cell not in (self.EMPTY, self.USER, self.COMPUTER)
               for row in self.field for cell in row):
            raise ValueError("board cells must be integers 0, 1, or 2")

    @property
    def board(self) -> List[List[int]]:
        return self.field

    @property
    def matrix(self) -> List[List[int]]:
        return self.field

    def copy(self) -> "GameBoard":
        return GameBoard([row[:] for row in self.field])

    @classmethod
    def empty(cls) -> "GameBoard":
        return cls([[cls.EMPTY] * cls.SIZE for _ in range(cls.SIZE)])

    @classmethod
    def from_matrix(cls, matrix: Iterable[Iterable[int]]) -> "GameBoard":
        return cls([list(row) for row in matrix])
