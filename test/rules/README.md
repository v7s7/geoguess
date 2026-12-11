# Firestore rules tests

`firestore.rules` guards scores, coins and friend lists — the parts a modified
client would go after. These tests prove the guards hold, against the real rules
engine in the Firestore emulator.

## Running

Needs Java for the emulator. It is installed via Homebrew but keg-only, so put
it on PATH first:

```bash
export JAVA_HOME=/opt/homebrew/opt/openjdk
export PATH="$JAVA_HOME/bin:$PATH"

cd test/rules
npm install --legacy-peer-deps
npm test
```

The emulator needs JDK 21 or newer — `openjdk@17` is also installed and
firebase-tools refuses it, so point `JAVA_HOME` at the unversioned formula as
above. `--legacy-peer-deps` is required because `@firebase/rules-unit-testing`
still declares a peer range below `firebase` 12.

40 cases: progress bounds, the leaderboard mirror, friend-array edits, account
deletion permissions, read access, bounded document creation, the daily
challenge board, and multiplayer rooms.

## What the bounds are for

Players write their own scores, so the rules cap how far one write may move
them. That does not make cheating impossible — nothing enforced client-side
can — but it turns "set totalScore to 2^31 in one request" into "make thousands
of requests", which is unattractive and visible in usage metrics. Moving score
submission into a Cloud Function is the airtight version, and needs the Blaze
plan.
