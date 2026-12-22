"""Tiny in-memory conversation store (per session, bounded)."""
from __future__ import annotations

from collections import OrderedDict, deque
from threading import Lock


class SessionStore:
    def __init__(self, max_sessions: int = 200, max_messages: int = 12):
        self._data: OrderedDict[str, deque] = OrderedDict()
        self.max_sessions, self.max_messages = max_sessions, max_messages
        self._lock = Lock()

    def history(self, sid: str) -> list[dict]:
        with self._lock:
            return list(self._data.get(sid, ()))

    def add_turn(self, sid: str, question: str, answer: str) -> None:
        with self._lock:
            d = self._data.setdefault(sid, deque(maxlen=self.max_messages))
            d.append({"role": "user", "content": question})
            d.append({"role": "assistant", "content": answer})
            self._data.move_to_end(sid)
            while len(self._data) > self.max_sessions:
                self._data.popitem(last=False)
