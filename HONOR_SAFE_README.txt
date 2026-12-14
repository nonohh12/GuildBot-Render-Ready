HONOUR-SAFE PATCH — what changed and why
========================================

Files touched: br_engine.py, main.py
New file:     honor_status.py
New file:     honor_guard.json (created automatically after the first match ends)

Nothing else was modified. Version strings, protobuf modules, guest generator,
dashboard and Procfile are untouched.


THE PROBLEM
-----------
Garena's honour score is not touched by the game version and it cannot be written
from the client. It only ever goes DOWN for three reasons, and all three were
happening in this bot:

1. Quitting a live match.
   The bot closed its UDP socket while the match was still running in three places:
     - pause/stop request  -> "break" out of the match loop then close
     - 120s of UDP silence -> declared "Finished naturally" and closed
       (main.py used only 30s, which is far below one BR match)
     - 25 min hard cap     -> break, close
   Every one of those is a QUIT as far as the server is concerned. That is the
   honour -1 you are seeing after "a few games".

2. Two live matches on the same account.
   MAX_CONCURRENT_MATCHES was 0 (unlimited), so one guest account could be pushed
   into match B while match A was still running. Joining B makes the server
   register a quit in A. Honour -1, every time, and it also means match A's glory
   was never credited.

3. Silent socket close instead of a clean RUDP goodbye.
   A dropped socket reads as an abnormal disconnect. RUDP has an explicit BYEBYE
   (cmd 4) which reads as a normal exit. The bot never used it.


WHAT THE PATCH DOES
-------------------
br_engine.py
  * MAX_CONCURRENT_MATCHES = 1   -> one live match per account, no overlap quits.
  * Pause no longer aborts. A pause only stops NEW matches; the running match
    plays out to its natural end (log says "finish this match first").
  * Idle handling: before giving up on a quiet match it re-sends HELLO up to
    HONOR_IDLE_REHANDSHAKE times and waits the full HONOR_MATCH_IDLE_TIMEOUT
    (420s) grace window instead of cutting at 120s.
  * Hard cap raised to HONOR_MAX_MATCH_DURATION (1800s) so a long BR + overtime
    is never truncated.
  * On any non-natural close it sends RUDP BYEBYE (cmd 4) twice before closing.
  * Honour guard (honor_guard.json): per-account counters of completed / idle /
    aborted matches. After HONOR_REST_AFTER_ABORTS (2) aborted matches in a row
    the account rests HONOR_REST_SECONDS (600s) instead of immediately rejoining.
    Optional hard budget: set HONOR_MAX_MATCHES_PER_ACCOUNT (0 = off, e.g. 6).
  * Every match end now logs its reason, so you can see whether it was clean.

main.py
  * Same three fixes on the alternate match path (the CMD 0300 handler):
    idle timeout 30s -> 420s with re-hello probes, pause drains instead of
    aborting, BYEBYE before close.

honor_status.py
  * Read-only report of the guard file:
        python honor_status.py
    "aborted" is the only column that costs honour. If it is non-zero, the
    session is still being cut somewhere — send me the log line.


HOW TO UPLOAD
-------------
Replace br_engine.py and main.py with the patched ones, keep everything else,
add honor_status.py. Then restart the service.

Render free tier: note that its disk is wiped on every restart/deploy, so
honor_guard.json will not survive there. That does not cause honour loss (the
guard is only a cooldown), but the per-account history resets. On a VPS or
Termux it persists.


WHAT THIS WILL AND WILL NOT DO
------------------------------
Will: stop the bleed. Honour stops dropping, and starts climbing back, because
      matches now actually finish (honour recovers from completed matches).
Will: raise glory per match, because a match you leave early pays nothing and a
      match you finish pays by placement/time survived.
Will not: make an account that is already below the ranked threshold instantly
      playable again. That one needs a few completed matches (normal BR counts,
      ranked does not until the score is back). Do not let those accounts quit
      either — that resets the progress.

The 500-1k vs 8-10k gap is not only honour. Per-match glory scales with placement
and survival time. A guest that dies in the first two minutes banks almost zero,
finished or not. Closing the quit gap is the cheap half of that gap; the rest is
survival (fewer, longer matches per account rather than fast churn).


TUNABLES (top of br_engine.py)
------------------------------
HONOR_SAFE_MODE               True   # False = old behaviour, for A/B comparison
HONOR_MAX_MATCH_DURATION      1800   # hard cap per match
HONOR_MATCH_IDLE_TIMEOUT      420    # max UDP silence before "match is over"
HONOR_IDLE_REHANDSHAKE        2      # HELLO probes inside that window
HONOR_GRACEFUL_LEAVE          True   # BYEBYE before close
HONOR_MAX_MATCHES_PER_ACCOUNT 0      # 0 = off, or e.g. 6 then rest
HONOR_REST_SECONDS            600    # rest length
HONOR_REST_AFTER_ABORTS       2      # aborts in a row -> rest
MAX_CONCURRENT_MATCHES        1      # do not raise this; 0 is what caused the bleed

If squad matchmaking starts stalling: that is MAX_CONCURRENT_MATCHES=1 working as
intended (all four members must be free at the same time). The squad loop already
waits up to 4s for peers to sync. Slower match rate is the price of not quitting.
