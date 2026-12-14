#!/usr/bin/env python3
"""Print the honour guard state (read-only).

    python honor_status.py

completed = server ended the match (honour-neutral, glory credited)
idle      = we guessed the match was over after the grace window (usually fine)
aborted   = we closed a live match = a quit for Garena = honour -1
"""
import json
import os
import time

HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, "honor_guard.json")


def main():
    if not os.path.exists(PATH):
        print("no honor_guard.json yet — it is created after the first match ends")
        return
    with open(PATH, "r", encoding="utf-8") as f:
        d = json.load(f)
    acc = d.get("accounts") or {}
    if not acc:
        print("guard file is empty")
        return
    now = int(time.time())
    print(f"{'uid':>14}  {'done':>5} {'idle':>5} {'abort':>6}  rest")
    rows = sorted(acc.items(), key=lambda kv: -int((kv[1] or {}).get("aborted", 0)))
    for uid, a in rows:
        rest = max(0, int(a.get("rest_until", 0) or 0) - now)
        print(f"{uid:>14}  {a.get('completed', 0):>5} {a.get('idle', 0):>5} "
              f"{a.get('aborted', 0):>6}  {'%ds' % rest if rest else '-'}")
    total_done = sum(int((a or {}).get("completed", 0)) for a in acc.values())
    total_abort = sum(int((a or {}).get("aborted", 0)) for a in acc.values())
    print(f"\ntotal: {total_done} clean, {total_abort} aborted"
          f"  (aborts are the only number that costs honour)")


if __name__ == "__main__":
    main()
