from __future__ import annotations

from dataclasses import dataclass
from uuid import UUID


@dataclass
class CurrentGameRequest:
    uuid: UUID
    field: list[list[int]]


@dataclass
class CurrentGameResponse:
    uuid: UUID
    field: list[list[int]]

    def to_dict(self) -> dict:
        return {"uuid": str(self.uuid), "field": [row[:] for row in self.field]}
