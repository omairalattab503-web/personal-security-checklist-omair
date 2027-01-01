import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'cyberelle-security';
const RULES_PATH = resolve(process.cwd(), '../../firestore.rules');

let testEnv;

function validProfile(uid, overrides = {}) {
  return {
    schemaVersion: 1,
    uid,
    displayName: 'Malak',
    avatarPresetId: null,
    syncEnabled: true,
    ageGateConfirmedAt: Timestamp.fromMillis(1700000000000),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    lastSyncAt: serverTimestamp(),
    ...overrides,
  };
}

function validPreferences(overrides = {}) {
  return {
    schemaVersion: 1,
    themeId: 'ramadanSerenity',
    legacySkin: 'instaDark',
    lastLightThemeId: 'yemeniHeritage',
    lastDarkThemeId: 'ramadanSerenity',
    fontStyle: 'editorial',
    language: 'ar',
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

function validLearning(overrides = {}) {
  return {
    schemaVersion: 1,
    completedLessonIds: ['auth-1', 'auth-2'],
    ignoredLessonIds: [],
    viewedLessonIds: ['auth-1', 'auth-2'],
    bookmarkedIds: ['item:auth-1'],
    readStoryIds: ['story-1'],
    threatBookmarkedIds: ['alert-1'],
    threatReadIds: ['alert-1'],
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

function validGamification(overrides = {}) {
  return {
    schemaVersion: 1,
    totalXp: 240,
    awardedEventIds: ['lesson:auth-1', 'lesson:auth-2'],
    recentTransactions: [{ eventId: 'lesson:auth-1', amount: 10 }],
    achievements: { first_step: { unlockedAt: '2027-01-01T00:00:00Z' } },
    dailyResults: { '2027-01-01': { passed: true } },
    lastLessonId: 'auth-2',
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(RULES_PATH, 'utf8'),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  await testEnv.cleanup();
});

describe('CYBERELLE Phase 02 — Default-Deny & Anti-Enumeration', () => {
  it('denies all unauthenticated reads and writes', async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'users', 'alice')));
    await assertFails(setDoc(doc(db, 'users', 'alice'), validProfile('alice')));
    await assertFails(getDoc(doc(db, 'users', 'alice', 'private', 'preferences')));
    await assertFails(getDoc(doc(db, 'public_posts', 'post-1')));
    await assertFails(setDoc(doc(db, 'public_posts', 'post-1'), { title: 'hack' }));
  });

  it('denies collection list queries on /users and /users/{uid}/private', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'alice'), validProfile('alice'));
      await setDoc(doc(db, 'users', 'bob'), validProfile('bob'));
      await setDoc(doc(db, 'users', 'alice', 'private', 'preferences'), validPreferences());
    });
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    await assertFails(getDocs(collection(aliceDb, 'users')));
    await assertFails(getDocs(collection(aliceDb, 'users', 'alice', 'private')));
  });

  it('denies unknown collections and unknown private doc IDs', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    await assertFails(setDoc(doc(aliceDb, 'users', 'alice', 'private', 'secrets'), { apiKey: 'x' }));
    await assertFails(getDoc(doc(aliceDb, 'users', 'alice', 'private', 'secrets')));
    await assertFails(setDoc(doc(aliceDb, 'admins', 'alice'), { role: 'admin' }));
  });
});

describe('CYBERELLE Phase 02 — Strict Owner Isolation', () => {
  it('blocks User A from reading, updating, or deleting User B docs', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'bob'), validProfile('bob'));
      await setDoc(doc(db, 'users', 'bob', 'private', 'preferences'), validPreferences());
      await setDoc(doc(db, 'users', 'bob', 'private', 'learning'), validLearning());
      await setDoc(doc(db, 'users', 'bob', 'private', 'gamification'), validGamification());
    });

    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    await assertFails(getDoc(doc(aliceDb, 'users', 'bob')));
    await assertFails(getDoc(doc(aliceDb, 'users', 'bob', 'private', 'preferences')));
    await assertFails(getDoc(doc(aliceDb, 'users', 'bob', 'private', 'learning')));
    await assertFails(getDoc(doc(aliceDb, 'users', 'bob', 'private', 'gamification')));
    await assertFails(updateDoc(doc(aliceDb, 'users', 'bob'), { displayName: 'pwn', updatedAt: serverTimestamp() }));
    await assertFails(deleteDoc(doc(aliceDb, 'users', 'bob')));
    await assertFails(deleteDoc(doc(aliceDb, 'users', 'bob', 'private', 'learning')));
  });
});

describe('CYBERELLE Phase 02 — /users/{uid} Profile Validation', () => {
  it('allows valid owner create, get, update, and delete', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const ref = doc(db, 'users', 'alice');
    await assertSucceeds(setDoc(ref, validProfile('alice')));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(updateDoc(ref, { displayName: 'Nour', updatedAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(ref));
  });

  it('rejects forbidden escalation, gender, email, birthDate, and Tier 1 fields', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const ref = doc(db, 'users', 'alice');
    for (const extra of [
      { role: 'admin' },
      { isAdmin: true },
      { permissions: ['*'] },
      { gender: 'female' },
      { sex: 'F' },
      { email: 'alice@example.com' },
      { birthDate: '2000-01-01' },
      { birthYear: 2000 },
      { apiKey: 'AIzaSyTest' },
      { conversations: [] },
      { trustedContact: { phone: '123' } },
      { incidents: [] },
    ]) {
      await assertFails(setDoc(ref, validProfile('alice', extra)));
    }
  });

  it('rejects uid mismatch, immutable createdAt mutation, forged updatedAt, and control chars', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const ref = doc(db, 'users', 'alice');
    await assertFails(setDoc(ref, validProfile('alice', { uid: 'bob' })));
    await assertFails(setDoc(ref, validProfile('alice', { updatedAt: Timestamp.fromMillis(1000) })));
    await assertFails(setDoc(ref, validProfile('alice', { createdAt: Timestamp.fromMillis(1000) })));
    await assertFails(setDoc(ref, validProfile('alice', { displayName: 'Bad\nName' })));
    await assertFails(setDoc(ref, validProfile('alice', { displayName: 'A'.repeat(61) })));

    await assertSucceeds(setDoc(ref, validProfile('alice')));
    await assertFails(updateDoc(ref, { uid: 'bob', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { createdAt: Timestamp.fromMillis(1000), updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { role: 'admin', updatedAt: serverTimestamp() }));
  });
});

describe('CYBERELLE Phase 02 — Private Preferences, Learning & Gamification', () => {
  it('validates preferences enums strictly on create and update', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const ref = doc(db, 'users', 'alice', 'private', 'preferences');
    await assertSucceeds(setDoc(ref, validPreferences()));
    await assertFails(updateDoc(ref, { themeId: 'nonExistentTheme', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { legacySkin: 'ramadanSerenity', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { fontStyle: 'comicSans', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { language: 'fr', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { extra: true, updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(ref, { themeId: 'obsidianGold', legacySkin: 'obsidianGold', language: 'en', updatedAt: serverTimestamp() }));
  });

  it('enforces learning list cardinality limits and blocks extra keys', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const ref = doc(db, 'users', 'alice', 'private', 'learning');
    await assertSucceeds(setDoc(ref, validLearning()));
    await assertFails(updateDoc(ref, {
      completedLessonIds: Array.from({ length: 501 }, (_, i) => `l-${i}`),
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(ref, {
      readStoryIds: Array.from({ length: 101 }, (_, i) => `s-${i}`),
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(ref, { apiKey: 'secret', updatedAt: serverTimestamp() }));
  });

  it('enforces gamification XP bounds, type safety (no float), and map limits', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const ref = doc(db, 'users', 'alice', 'private', 'gamification');
    await assertSucceeds(setDoc(ref, validGamification()));
    await assertFails(updateDoc(ref, { totalXp: -1, updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { totalXp: 1000001, updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { totalXp: '999', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { totalXp: 12.5, updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, {
      recentTransactions: Array.from({ length: 201 }, (_, i) => ({ id: i })),
      updatedAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(ref, {
      achievements: Object.fromEntries(Array.from({ length: 51 }, (_, i) => [`a${i}`, {}])),
      updatedAt: serverTimestamp(),
    }));
  });

  it('supports atomic 4-document WriteBatch creation and Spark self-service deletion', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    const createBatch = writeBatch(db);
    createBatch.set(doc(db, 'users', 'alice'), validProfile('alice'));
    createBatch.set(doc(db, 'users', 'alice', 'private', 'preferences'), validPreferences());
    createBatch.set(doc(db, 'users', 'alice', 'private', 'learning'), validLearning());
    createBatch.set(doc(db, 'users', 'alice', 'private', 'gamification'), validGamification());
    await assertSucceeds(createBatch.commit());

    const deleteBatch = writeBatch(db);
    deleteBatch.delete(doc(db, 'users', 'alice', 'private', 'preferences'));
    deleteBatch.delete(doc(db, 'users', 'alice', 'private', 'learning'));
    deleteBatch.delete(doc(db, 'users', 'alice', 'private', 'gamification'));
    deleteBatch.delete(doc(db, 'users', 'alice'));
    await assertSucceeds(deleteBatch.commit());

    const snap = await getDoc(doc(db, 'users', 'alice'));
    if (snap.exists()) throw new Error('Expected /users/alice to be deleted');
  });
});
