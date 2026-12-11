// Exercises firestore.rules against the emulator.
//
// These rules gate scores, coins and friend lists — the parts a modified
// client would go after — so they are worth proving rather than assuming.

import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import { readFileSync } from 'fs';
import { doc, setDoc, updateDoc, deleteDoc, getDoc } from 'firebase/firestore';

const ALICE = 'alice';
const BOB = 'bob';

let env;
let pass = 0;
let fail = 0;

async function check(name, fn) {
  try {
    await fn();
    console.log(`  PASS  ${name}`);
    pass++;
  } catch (e) {
    console.log(`  FAIL  ${name}\n        ${e.message.split('\n')[0]}`);
    fail++;
  }
}

// Seeds a document bypassing rules, so each test starts from a known state.
async function seed(path, data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), path), data);
  });
}

const baseProfile = (uid, extra = {}) => ({
  uid,
  username: uid,
  totalScore: 1000,
  gamesPlayed: 10,
  gamesWon: 5,
  speedHighScore: 200,
  eloRating: 1000,
  geoCoins: 100,
  friends: [],
  ...extra,
});

env = await initializeTestEnvironment({
  projectId: 'geo-guess-rules-test',
  firestore: {
    rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    host: '127.0.0.1',
    port: 8080,
  },
});

const alice = env.authenticatedContext(ALICE).firestore();
const bob = env.authenticatedContext(BOB).firestore();
const anon = env.unauthenticatedContext().firestore();

console.log('\n── Progress bounds ───────────────────────────────────────────');

await check('a normal game result is accepted', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertSucceeds(
    updateDoc(doc(alice, `users/${ALICE}`), {
      totalScore: 1800, gamesPlayed: 11, gamesWon: 6,
    }),
  );
});

await check('an absurd score is rejected', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertFails(
    updateDoc(doc(alice, `users/${ALICE}`), { totalScore: 999999999 }),
  );
});

await check('score cannot go backwards', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertFails(
    updateDoc(doc(alice, `users/${ALICE}`), { totalScore: 500 }),
  );
});

await check('a normal ELO swing is accepted', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertSucceeds(
    updateDoc(doc(alice, `users/${ALICE}`), { eloRating: 1025 }),
  );
});

await check('an ELO jump to the top is rejected', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertFails(
    updateDoc(doc(alice, `users/${ALICE}`), { eloRating: 99999 }),
  );
});

await check('spending coins is accepted', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertSucceeds(
    updateDoc(doc(alice, `users/${ALICE}`), { geoCoins: 0 }),
  );
});

await check('minting coins is rejected', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertFails(
    updateDoc(doc(alice, `users/${ALICE}`), { geoCoins: 1000000 }),
  );
});

await check('non-ranked fields stay unconstrained', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertSucceeds(
    updateDoc(doc(alice, `users/${ALICE}`), {
      activeAvatarBorder: 'border_gold',
      achievements: ['first_steps', 'speed_demon'],
    }),
  );
});

console.log('\n── Leaderboard mirrors the same bounds ──────────────────────');

await check('a normal leaderboard mirror is accepted', async () => {
  await seed(`leaderboard/${ALICE}`, { username: 'alice', totalScore: 1000, eloRating: 1000 });
  await assertSucceeds(
    updateDoc(doc(alice, `leaderboard/${ALICE}`), { totalScore: 1800 }),
  );
});

await check('an absurd leaderboard score is rejected', async () => {
  await seed(`leaderboard/${ALICE}`, { username: 'alice', totalScore: 1000, eloRating: 1000 });
  await assertFails(
    updateDoc(doc(alice, `leaderboard/${ALICE}`), { totalScore: 999999999 }),
  );
});

await check('you cannot write another player leaderboard row', async () => {
  await seed(`leaderboard/${BOB}`, { username: 'bob', totalScore: 50 });
  await assertFails(
    updateDoc(doc(alice, `leaderboard/${BOB}`), { totalScore: 60 }),
  );
});

await check('continent stars mirror is accepted', async () => {
  await seed(`leaderboard/${ALICE}`, { username: 'alice', totalScore: 1000 });
  await assertSucceeds(
    updateDoc(doc(alice, `leaderboard/${ALICE}`), {
      continentStars: { Asia: 3 },
    }),
  );
});

console.log('\n── Friends array ────────────────────────────────────────────');

await check('accepting a request adds only yourself', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE, { friends: [] }));
  await assertSucceeds(
    updateDoc(doc(bob, `users/${ALICE}`), {
      friends: [{ uid: BOB, username: 'bob' }],
    }),
  );
});

await check('you cannot add a third party to someone list', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE, { friends: [] }));
  await assertFails(
    updateDoc(doc(bob, `users/${ALICE}`), {
      friends: [{ uid: 'carol', username: 'carol' }],
    }),
  );
});

await check('you can remove yourself (also used by account deletion)', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE, {
    friends: [{ uid: BOB, username: 'bob' }],
  }));
  await assertSucceeds(
    updateDoc(doc(bob, `users/${ALICE}`), { friends: [] }),
  );
});

await check('you cannot wipe someone else friends list', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE, {
    friends: [
      { uid: 'carol', username: 'carol' },
      { uid: 'dave', username: 'dave' },
    ],
  }));
  await assertFails(
    updateDoc(doc(bob, `users/${ALICE}`), { friends: [] }),
  );
});

await check('you cannot smuggle a score change alongside a friends edit', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE, { friends: [] }));
  await assertFails(
    updateDoc(doc(bob, `users/${ALICE}`), {
      friends: [{ uid: BOB, username: 'bob' }],
      totalScore: 999999,
    }),
  );
});

console.log('\n── Account deletion ─────────────────────────────────────────');

await check('you can delete your own profile', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertSucceeds(deleteDoc(doc(alice, `users/${ALICE}`)));
});

await check('you can delete your own leaderboard row', async () => {
  await seed(`leaderboard/${ALICE}`, { username: 'alice', totalScore: 10 });
  await assertSucceeds(deleteDoc(doc(alice, `leaderboard/${ALICE}`)));
});

await check('you can release your own username claim', async () => {
  await seed('usernames/alice', { uid: ALICE });
  await assertSucceeds(deleteDoc(doc(alice, 'usernames/alice')));
});

await check('you cannot release someone else username', async () => {
  await seed('usernames/bob', { uid: BOB });
  await assertFails(deleteDoc(doc(alice, 'usernames/bob')));
});

await check('you cannot delete another player profile', async () => {
  await seed(`users/${BOB}`, baseProfile(BOB));
  await assertFails(deleteDoc(doc(alice, `users/${BOB}`)));
});

console.log('\n── Basic access ─────────────────────────────────────────────');

await check('signed-out cannot read profiles', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertFails(getDoc(doc(anon, `users/${ALICE}`)));
});

await check('signed-in can read other profiles (friends, boards)', async () => {
  await seed(`users/${ALICE}`, baseProfile(ALICE));
  await assertSucceeds(getDoc(doc(bob, `users/${ALICE}`)));
});

await check('username ledger stays world-readable for sign-up', async () => {
  await seed('usernames/taken', { uid: ALICE });
  await assertSucceeds(getDoc(doc(anon, 'usernames/taken')));
});

console.log('\n── Creating a document cannot outrun updating one ───────────');

// Every bound above guards `update`. Deleting a row you own is legitimate —
// account deletion needs it — so `create` has to be guarded too, or the bounds
// are opt-out.
async function wipe(path) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await deleteDoc(doc(ctx.firestore(), path));
  });
}

await check('the profile written at sign-up is accepted', async () => {
  await wipe(`users/${ALICE}`);
  await assertSucceeds(
    setDoc(doc(alice, `users/${ALICE}`), {
      uid: ALICE, username: 'alice', totalScore: 0, gamesPlayed: 0,
      gamesWon: 0, speedHighScore: 0, eloRating: 1000, geoCoins: 0, friends: [],
    }),
  );
});

await check('the leaderboard row written at sign-up is accepted', async () => {
  await wipe(`leaderboard/${ALICE}`);
  await assertSucceeds(
    setDoc(doc(alice, `leaderboard/${ALICE}`), {
      username: 'alice', totalScore: 0, gamesPlayed: 0, gamesWon: 0,
      eloRating: 1000, continentStars: {},
    }),
  );
});

await check('a deleted profile cannot come back inflated', async () => {
  await wipe(`users/${ALICE}`);
  await assertFails(
    setDoc(doc(alice, `users/${ALICE}`), {
      uid: ALICE, username: 'alice', totalScore: 999999999, eloRating: 1000,
    }),
  );
});

await check('a deleted leaderboard row cannot come back inflated', async () => {
  await wipe(`leaderboard/${ALICE}`);
  await assertFails(
    setDoc(doc(alice, `leaderboard/${ALICE}`), {
      username: 'alice', totalScore: 999999999,
    }),
  );
});

await check('a rebuilt row cannot start at the top of the ELO ladder', async () => {
  await wipe(`leaderboard/${ALICE}`);
  await assertFails(
    setDoc(doc(alice, `leaderboard/${ALICE}`), {
      username: 'alice', totalScore: 0, eloRating: 99999,
    }),
  );
});

console.log('\n── Daily challenge board ────────────────────────────────────');

const DAY = '2026-09-02';

await check('a real daily result is accepted', async () => {
  await assertSucceeds(
    setDoc(doc(alice, `dailyChallenges/${DAY}/entries/${ALICE}`), {
      uid: ALICE, username: 'alice', score: 6200, correct: 9, total: 10,
      elapsedMs: 48000,
    }),
  );
});

await check('a daily score beyond ten questions is rejected', async () => {
  await assertFails(
    setDoc(doc(alice, `dailyChallenges/${DAY}/entries/${ALICE}`), {
      uid: ALICE, username: 'alice', score: 500000, correct: 10, total: 10,
      elapsedMs: 48000,
    }),
  );
});

await check('a negative time cannot steal the tie-break', async () => {
  await assertFails(
    setDoc(doc(alice, `dailyChallenges/${DAY}/entries/${ALICE}`), {
      uid: ALICE, username: 'alice', score: 8000, correct: 10, total: 10,
      elapsedMs: -999999,
    }),
  );
});

await check('inflating the question count does not raise the ceiling', async () => {
  await assertFails(
    setDoc(doc(alice, `dailyChallenges/${DAY}/entries/${ALICE}`), {
      uid: ALICE, username: 'alice', score: 900000, correct: 900, total: 900,
      elapsedMs: 1000,
    }),
  );
});

await check('you cannot post a result on someone else behalf', async () => {
  await assertFails(
    setDoc(doc(bob, `dailyChallenges/${DAY}/entries/${ALICE}`), {
      uid: ALICE, username: 'alice', score: 0, correct: 0, total: 10,
      elapsedMs: 1000,
    }),
  );
});

console.log('\n── Multiplayer rooms ────────────────────────────────────────');

const waitingRoom = {
  status: 'waiting',
  player1Uid: BOB, player1Name: 'bob', player1Score: 0, player1Index: 0,
  player1Finished: false,
  player2Uid: null, player2Name: null, player2Score: 0, player2Index: 0,
  player2Finished: false,
};

await check('claiming the free seat in a waiting room is accepted', async () => {
  await seed('rooms/r1', waitingRoom);
  await assertSucceeds(
    updateDoc(doc(alice, 'rooms/r1'), {
      player2Uid: ALICE, player2Name: 'alice', status: 'playing',
    }),
  );
});

await check('a player reporting their own score is accepted', async () => {
  await seed('rooms/r2', { ...waitingRoom, player2Uid: ALICE, status: 'playing' });
  await assertSucceeds(
    updateDoc(doc(alice, 'rooms/r2'), { player2Score: 4200, player2Index: 7 }),
  );
});

await check('an impossible match score is rejected', async () => {
  await seed('rooms/r3', { ...waitingRoom, player2Uid: ALICE, status: 'playing' });
  await assertFails(
    updateDoc(doc(alice, 'rooms/r3'), { player2Score: 999999 }),
  );
});

await check('the joiner cannot take the first seat as well', async () => {
  await seed('rooms/r4', waitingRoom);
  await assertFails(
    updateDoc(doc(alice, 'rooms/r4'), {
      player1Uid: ALICE, player2Uid: ALICE, status: 'playing',
    }),
  );
});

await check('a stranger cannot write into a match in progress', async () => {
  await seed('rooms/r5', {
    ...waitingRoom, player1Uid: 'carol', player2Uid: 'dave', status: 'playing',
  });
  await assertFails(
    updateDoc(doc(alice, 'rooms/r5'), { player1Score: 0 }),
  );
});

console.log(`\n${pass} passed, ${fail} failed\n`);
await env.cleanup();
process.exit(fail === 0 ? 0 : 1);
