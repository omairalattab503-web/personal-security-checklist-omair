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
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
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

// =========================================================================
// Phase 04 M2 — Dual-Layer RBAC, Bookmarks & Dynamic Publishing Collections
// =========================================================================

async function seedAdminRole(uid, role, active = true) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'admin_roles', uid), {
      schemaVersion: 1,
      uid,
      role,
      active,
      displayName: `${role} user`,
      assignedByUid: 'bootstrap-cli',
      createdAt: Timestamp.fromMillis(1700000000000),
      updatedAt: Timestamp.fromMillis(1700000000000),
      revokedAt: active ? null : Timestamp.fromMillis(1700000001000),
    });
  });
}

function staffCtx(uid, role, emailVerified = true) {
  return testEnv.authenticatedContext(uid, {
    email_verified: emailVerified,
    cyberelleRole: role,
  });
}

describe('CYBERELLE Phase 04 M2 — /users/{uid}/private/post_bookmarks', () => {
  it('allows owner CRUD with strict schema and blocks cross-user, list, oversize, and extra keys', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();
    const ref = doc(aliceDb, 'users', 'alice', 'private', 'post_bookmarks');

    await assertSucceeds(setDoc(ref, {
      schemaVersion: 1,
      postIds: ['post-1', 'post-2'],
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(getDoc(ref));
    await assertFails(getDocs(collection(aliceDb, 'users', 'alice', 'private')));
    await assertFails(getDoc(doc(bobDb, 'users', 'alice', 'private', 'post_bookmarks')));
    await assertFails(updateDoc(ref, {
      postIds: Array.from({ length: 301 }, (_, i) => `p-${i}`),
      updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(ref, {
      schemaVersion: 1,
      postIds: ['post-1'],
      extra: true,
      updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(deleteDoc(ref));
  });
});

describe('CYBERELLE Phase 04 M2/M9 — Posts (Staff-Only), Public Posts, Categories & Tags Visibility', () => {
  it('locks raw /posts strictly to editorial staff while exposing only published+public /public_posts to public', async () => {
    const past = Timestamp.fromMillis(Date.now() - 60_000);

    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'posts', 'pub-public'), {
        status: 'published',
        visibility: 'public',
        publishedAt: past,
        titleEn: 'Editorial Copy',
      });
      await setDoc(doc(db, 'posts', 'pub-internal'), {
        status: 'published',
        visibility: 'internal',
        publishedAt: past,
        titleEn: 'Internal Only',
      });
      await setDoc(doc(db, 'posts', 'draft-1'), {
        status: 'draft',
        visibility: 'public',
        publishedAt: null,
        titleEn: 'Secret Draft',
      });
      await setDoc(doc(db, 'posts', 'review-1'), {
        status: 'in_review',
        visibility: 'public',
        publishedAt: null,
      });
      await setDoc(doc(db, 'posts', 'sched-1'), {
        status: 'scheduled',
        visibility: 'public',
        publishedAt: null,
      });
      await setDoc(doc(db, 'posts', 'arch-1'), {
        status: 'archived',
        visibility: 'public',
        publishedAt: past,
      });
      await setDoc(doc(db, 'public_posts', 'pub-public'), {
        status: 'published',
        visibility: 'public',
        publishedAt: past,
        titleEn: 'Public Guide',
      });
    });

    await seedAdminRole('ed-1', 'editor', true);
    await seedAdminRole('revoked-1', 'admin', false);
    await seedAdminRole('mismatch-1', 'editor', true);

    const anonDb = testEnv.unauthenticatedContext().firestore();
    const userDb = testEnv.authenticatedContext('normal-1', { email_verified: true }).firestore();
    const unverifiedEdDb = staffCtx('ed-1', 'editor', false).firestore();
    const revokedAdminDb = staffCtx('revoked-1', 'admin', true).firestore();
    const mismatchAdminDb = staffCtx('mismatch-1', 'admin', true).firestore();
    const editorDb = staffCtx('ed-1', 'editor', true).firestore();

    // Raw editorial /posts is STRICTLY hidden from anon and ordinary users (even if published!)
    for (const db of [anonDb, userDb]) {
      await assertFails(getDoc(doc(db, 'posts', 'pub-public')));
      await assertFails(getDocs(query(
        collection(db, 'posts'),
        where('status', '==', 'published'),
        where('visibility', '==', 'public'),
      )));
      await assertFails(getDoc(doc(db, 'posts', 'pub-internal')));
      await assertFails(getDoc(doc(db, 'posts', 'draft-1')));
      await assertFails(getDoc(doc(db, 'posts', 'review-1')));
      await assertFails(getDoc(doc(db, 'posts', 'sched-1')));
      await assertFails(getDoc(doc(db, 'posts', 'arch-1')));
      await assertFails(getDocs(collection(db, 'posts')));

      // Public reads go exclusively through /public_posts
      await assertSucceeds(getDoc(doc(db, 'public_posts', 'pub-public')));
      await assertSucceeds(getDocs(query(
        collection(db, 'public_posts'),
        where('status', '==', 'published'),
        where('visibility', '==', 'public'),
      )));
    }

    // Unverified email, revoked admin, or mismatched role claim CANNOT read /posts
    for (const db of [unverifiedEdDb, revokedAdminDb, mismatchAdminDb]) {
      await assertFails(getDoc(doc(db, 'posts', 'draft-1')));
      await assertFails(getDoc(doc(db, 'posts', 'pub-public')));
    }

    // Active verified editor CAN read drafts/internal/archived in /posts
    await assertSucceeds(getDoc(doc(editorDb, 'posts', 'draft-1')));
    await assertSucceeds(getDoc(doc(editorDb, 'posts', 'pub-internal')));
    await assertSucceeds(getDoc(doc(editorDb, 'posts', 'arch-1')));

    // ZERO direct client writes permitted even for active verified super_admin
    await seedAdminRole('sa-1', 'super_admin', true);
    const superDb = staffCtx('sa-1', 'super_admin', true).firestore();
    await assertFails(setDoc(doc(superDb, 'posts', 'hack'), { status: 'published' }));
    await assertFails(updateDoc(doc(superDb, 'posts', 'pub-public'), { titleEn: 'Hijack' }));
    await assertFails(deleteDoc(doc(superDb, 'posts', 'pub-public')));
  });

  it('exposes only active categories/tags to public and denies all client writes', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'categories', 'cat-on'), { active: true, nameEn: 'Safety' });
      await setDoc(doc(db, 'categories', 'cat-off'), { active: false, nameEn: 'Hidden' });
      await setDoc(doc(db, 'tags', 'tag-on'), { active: true, nameEn: '2FA' });
      await setDoc(doc(db, 'tags', 'tag-off'), { active: false, nameEn: 'Old' });
    });
    await seedAdminRole('ed-1', 'editor', true);
    await seedAdminRole('ad-1', 'admin', true);

    const anonDb = testEnv.unauthenticatedContext().firestore();
    const editorDb = staffCtx('ed-1', 'editor', true).firestore();
    const adminDb = staffCtx('ad-1', 'admin', true).firestore();

    await assertSucceeds(getDoc(doc(anonDb, 'categories', 'cat-on')));
    await assertFails(getDoc(doc(anonDb, 'categories', 'cat-off')));
    await assertSucceeds(getDoc(doc(editorDb, 'categories', 'cat-off')));
    await assertSucceeds(getDoc(doc(anonDb, 'tags', 'tag-on')));
    await assertFails(getDoc(doc(anonDb, 'tags', 'tag-off')));
    await assertSucceeds(getDoc(doc(editorDb, 'tags', 'tag-off')));

    await assertFails(setDoc(doc(adminDb, 'categories', 'cat-new'), { active: true }));
    await assertFails(setDoc(doc(adminDb, 'tags', 'tag-new'), { active: true }));
  });
});

describe('CYBERELLE Phase 04 M2 — Media, Tickets, Notifications, Roles, Logs, Jobs & Settings', () => {
  it('enforces strict role-based read boundaries and blocks ALL client writes', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'media', 'm1'), { status: 'ready' });
      await setDoc(doc(db, 'media_upload_tickets', 't1'), { status: 'pending' });
      await setDoc(doc(db, 'notifications', 'n1'), { status: 'sent' });
      await setDoc(doc(db, 'admin_activity_logs', 'log-ed'), { actorUid: 'ed-1', action: 'post.draft' });
      await setDoc(doc(db, 'admin_activity_logs', 'log-ad'), { actorUid: 'ad-1', action: 'post.publish' });
      await setDoc(doc(db, 'publishing_jobs', 'j1'), { status: 'pending' });
      await setDoc(doc(db, 'platform_settings', 'public'), { publishingEnabled: true });
      await setDoc(doc(db, 'platform_settings', 'admin'), { maxImageBytes: 8388608 });
    });

    await seedAdminRole('ed-1', 'editor', true);
    await seedAdminRole('ad-1', 'admin', true);
    await seedAdminRole('sa-1', 'super_admin', true);

    const anonDb = testEnv.unauthenticatedContext().firestore();
    const userDb = testEnv.authenticatedContext('user-1', { email_verified: true }).firestore();
    const editorDb = staffCtx('ed-1', 'editor', true).firestore();
    const adminDb = staffCtx('ad-1', 'admin', true).firestore();
    const superDb = staffCtx('sa-1', 'super_admin', true).firestore();

    // Media: editorial staff only, no client writes
    await assertFails(getDoc(doc(anonDb, 'media', 'm1')));
    await assertFails(getDoc(doc(userDb, 'media', 'm1')));
    await assertSucceeds(getDoc(doc(editorDb, 'media', 'm1')));
    await assertFails(setDoc(doc(superDb, 'media', 'm2'), { status: 'ready' }));

    // Upload tickets: denied to ALL clients (including super_admin)
    await assertFails(getDoc(doc(superDb, 'media_upload_tickets', 't1')));
    await assertFails(setDoc(doc(superDb, 'media_upload_tickets', 't2'), { status: 'pending' }));

    // Notifications & publishing_jobs: admin+ read only, no client writes
    await assertFails(getDoc(doc(editorDb, 'notifications', 'n1')));
    await assertSucceeds(getDoc(doc(adminDb, 'notifications', 'n1')));
    await assertFails(setDoc(doc(superDb, 'notifications', 'n2'), { status: 'sent' }));
    await assertFails(getDoc(doc(editorDb, 'publishing_jobs', 'j1')));
    await assertSucceeds(getDoc(doc(adminDb, 'publishing_jobs', 'j1')));
    await assertFails(setDoc(doc(superDb, 'publishing_jobs', 'j2'), { status: 'pending' }));

    // admin_roles: own get, super_admin list, ZERO client writes (no self-escalation!)
    await assertSucceeds(getDoc(doc(editorDb, 'admin_roles', 'ed-1')));
    await assertFails(getDoc(doc(editorDb, 'admin_roles', 'ad-1')));
    await assertFails(getDocs(collection(adminDb, 'admin_roles')));
    await assertSucceeds(getDocs(collection(superDb, 'admin_roles')));
    await assertFails(setDoc(doc(userDb, 'admin_roles', 'user-1'), { role: 'super_admin', active: true }));
    await assertFails(setDoc(doc(superDb, 'admin_roles', 'user-1'), { role: 'admin', active: true }));

    // admin_activity_logs: editor own only, admin+ all, ZERO client writes
    await assertFails(getDoc(doc(userDb, 'admin_activity_logs', 'log-ed')));
    await assertSucceeds(getDoc(doc(editorDb, 'admin_activity_logs', 'log-ed')));
    await assertFails(getDoc(doc(editorDb, 'admin_activity_logs', 'log-ad')));
    await assertSucceeds(getDoc(doc(adminDb, 'admin_activity_logs', 'log-ad')));
    await assertFails(setDoc(doc(superDb, 'admin_activity_logs', 'log-fake'), { action: 'forge' }));

    // platform_settings: public get allowed, admin get admin+, list & writes denied
    await assertSucceeds(getDoc(doc(anonDb, 'platform_settings', 'public')));
    await assertFails(getDocs(collection(anonDb, 'platform_settings')));
    await assertFails(getDoc(doc(editorDb, 'platform_settings', 'admin')));
    await assertSucceeds(getDoc(doc(adminDb, 'platform_settings', 'admin')));
    await assertFails(setDoc(doc(superDb, 'platform_settings', 'public'), { publishingEnabled: false }));
    await assertFails(setDoc(doc(superDb, 'platform_settings', 'admin'), { maxImageBytes: 1 }));
  });
});

describe('CYBERELLE Phase 04 M5 — Post Versions & Content-Type Visibility', () => {
  it('restricts /posts/{postId}/versions to active verified editorial staff and denies all client writes', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'posts', 'alert-pub'), {
        status: 'published',
        visibility: 'public',
        contentType: 'security_alert',
        alertSeverity: 'critical',
        publishedAt: Timestamp.now(),
      });
      await setDoc(doc(db, 'posts', 'story-draft'), {
        status: 'draft',
        visibility: 'public',
        contentType: 'story',
      });
      await setDoc(doc(db, 'posts', 'alert-pub', 'versions', 'v0001'), {
        schemaVersion: 1,
        versionNumber: 1,
        changeType: 'create',
        status: 'draft',
      });
      await setDoc(doc(db, 'posts', 'alert-pub', 'versions', 'v0002'), {
        schemaVersion: 1,
        versionNumber: 2,
        changeType: 'transition',
        status: 'published',
      });
    });

    await seedAdminRole('ed-1', 'editor', true);
    await seedAdminRole('ad-1', 'admin', true);
    await seedAdminRole('sa-1', 'super_admin', true);

    const anonDb = testEnv.unauthenticatedContext().firestore();
    const userDb = testEnv.authenticatedContext('user-1', { email_verified: true }).firestore();
    const unverifiedEdDb = staffCtx('ed-1', 'editor', false).firestore();
    const editorDb = staffCtx('ed-1', 'editor', true).firestore();
    const adminDb = staffCtx('ad-1', 'admin', true).firestore();
    const superDb = staffCtx('sa-1', 'super_admin', true).firestore();

    // Public visibility checks for security_alert and story on /posts (staff-only in M9)
    await assertFails(getDoc(doc(anonDb, 'posts', 'alert-pub')));
    await assertFails(getDoc(doc(anonDb, 'posts', 'story-draft')));

    // Versions: strictly hidden from anon, regular users, and unverified staff
    await assertFails(getDoc(doc(anonDb, 'posts', 'alert-pub', 'versions', 'v0001')));
    await assertFails(getDocs(collection(anonDb, 'posts', 'alert-pub', 'versions')));
    await assertFails(getDoc(doc(userDb, 'posts', 'alert-pub', 'versions', 'v0001')));
    await assertFails(getDocs(collection(userDb, 'posts', 'alert-pub', 'versions')));
    await assertFails(getDoc(doc(unverifiedEdDb, 'posts', 'alert-pub', 'versions', 'v0001')));

    // Active verified editorial staff can read & list version history
    for (const db of [editorDb, adminDb, superDb]) {
      await assertSucceeds(getDoc(doc(db, 'posts', 'alert-pub', 'versions', 'v0001')));
      await assertSucceeds(getDocs(collection(db, 'posts', 'alert-pub', 'versions')));
    }

    // ZERO direct client writes to versions even for super_admin
    for (const db of [editorDb, adminDb, superDb]) {
      await assertFails(setDoc(doc(db, 'posts', 'alert-pub', 'versions', 'v0003'), { versionNumber: 3 }));
      await assertFails(updateDoc(doc(db, 'posts', 'alert-pub', 'versions', 'v0001'), { status: 'archived' }));
      await assertFails(deleteDoc(doc(db, 'posts', 'alert-pub', 'versions', 'v0001')));
    }
  });
});

describe('CYBERELLE Phase 04 M8/M9 — Editorial Metadata, /public_posts Scheduled Visibility & Rate-Limit Isolation', () => {
  it('enforces publishedAt <= request.time on /public_posts get and blocks premature/malformed docs', async () => {
    const past = Timestamp.fromMillis(Date.now() - 60_000);
    const future = Timestamp.fromMillis(Date.now() + 60 * 60_000);

    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'public_posts', 'pub-valid'), {
        status: 'published',
        visibility: 'public',
        publishedAt: past,
        titleEn: 'Clean Public Post',
      });
      await setDoc(doc(db, 'public_posts', 'pub-future'), {
        status: 'published',
        visibility: 'public',
        publishedAt: future,
        titleEn: 'Future Scheduled Post',
      });
      await setDoc(doc(db, 'public_posts', 'pub-no-ts'), {
        status: 'published',
        visibility: 'public',
        publishedAt: null,
        titleEn: 'Missing Timestamp Post',
      });
      await setDoc(doc(db, 'public_posts', 'pub-str-ts'), {
        status: 'published',
        visibility: 'public',
        publishedAt: '2026-01-01T00:00:00Z',
        titleEn: 'String Timestamp Post',
      });
      await setDoc(doc(db, 'public_posts', 'pub-scheduled'), {
        status: 'scheduled',
        visibility: 'public',
        publishedAt: past,
        titleEn: 'Scheduled Status',
      });
      await setDoc(doc(db, 'public_posts', 'pub-internal'), {
        status: 'published',
        visibility: 'internal',
        publishedAt: past,
        titleEn: 'Internal Visibility',
      });
      await setDoc(doc(db, 'posts', 'pub-valid', 'editorial', 'meta'), {
        authorUid: 'ed-1',
        updatedByUid: 'ad-1',
        lastReviewNote: 'Confidential reviewer feedback',
        notificationSentAt: Timestamp.now(),
      });
      await setDoc(doc(db, 'notification_idempotency', 'hash-1'), {
        notificationId: 'n1',
      });
      await setDoc(doc(db, 'notification_rate_limits', 'platform'), {
        timestamps: [Date.now()],
      });
    });

    await seedAdminRole('ed-1', 'editor', true);
    await seedAdminRole('ad-1', 'admin', true);
    await seedAdminRole('sa-1', 'super_admin', true);

    const anonDb = testEnv.unauthenticatedContext().firestore();
    const userDb = testEnv.authenticatedContext('u-1', { email_verified: true }).firestore();
    const unverifiedEdDb = staffCtx('ed-1', 'editor', false).firestore();
    const editorDb = staffCtx('ed-1', 'editor', true).firestore();
    const adminDb = staffCtx('ad-1', 'admin', true).firestore();
    const superDb = staffCtx('sa-1', 'super_admin', true).firestore();

    // Valid past public_posts -> readable on get; unfiltered list denied
    for (const db of [anonDb, userDb]) {
      await assertSucceeds(getDoc(doc(db, 'public_posts', 'pub-valid')));
      await assertFails(getDocs(collection(db, 'public_posts')));

      // Future-dated, null-ts, string-ts, scheduled, and internal docs MUST be denied on direct get
      await assertFails(getDoc(doc(db, 'public_posts', 'pub-future')));
      await assertFails(getDoc(doc(db, 'public_posts', 'pub-no-ts')));
      await assertFails(getDoc(doc(db, 'public_posts', 'pub-str-ts')));
      await assertFails(getDoc(doc(db, 'public_posts', 'pub-scheduled')));
      await assertFails(getDoc(doc(db, 'public_posts', 'pub-internal')));
    }

    // Filtered public list works for legitimate mobile queries
    await assertSucceeds(getDocs(query(
      collection(anonDb, 'public_posts'),
      where('status', '==', 'published'),
      where('visibility', '==', 'public'),
    )));

    // Staff can inspect future/malformed projection entries for debugging, zero client writes
    await assertSucceeds(getDoc(doc(editorDb, 'public_posts', 'pub-future')));
    await assertFails(setDoc(doc(superDb, 'public_posts', 'forged'), { status: 'published', visibility: 'public', publishedAt: past }));
    await assertFails(updateDoc(doc(superDb, 'public_posts', 'pub-valid'), { titleEn: 'Hijack' }));
    await assertFails(deleteDoc(doc(superDb, 'public_posts', 'pub-valid')));

    // Internal notification idempotency & rate-limit buckets strictly denied to ALL clients
    for (const db of [anonDb, userDb, adminDb, superDb]) {
      await assertFails(getDoc(doc(db, 'notification_idempotency', 'hash-1')));
      await assertFails(setDoc(doc(db, 'notification_idempotency', 'hash-2'), { x: 1 }));
      await assertFails(getDoc(doc(db, 'notification_rate_limits', 'platform')));
      await assertFails(setDoc(doc(db, 'notification_rate_limits', 'platform'), { timestamps: [] }));
      await assertFails(deleteDoc(doc(db, 'notification_rate_limits', 'platform')));
    }

    // Confidential editorial metadata: strictly staff-only, zero client writes
    await assertFails(getDoc(doc(anonDb, 'posts', 'pub-valid', 'editorial', 'meta')));
    await assertFails(getDoc(doc(userDb, 'posts', 'pub-valid', 'editorial', 'meta')));
    await assertFails(getDoc(doc(unverifiedEdDb, 'posts', 'pub-valid', 'editorial', 'meta')));
    await assertSucceeds(getDoc(doc(editorDb, 'posts', 'pub-valid', 'editorial', 'meta')));
    await assertSucceeds(getDocs(collection(adminDb, 'posts', 'pub-valid', 'editorial')));
    await assertFails(setDoc(doc(adminDb, 'posts', 'pub-valid', 'editorial', 'meta'), { lastReviewNote: 'tamper' }));
    await assertFails(deleteDoc(doc(adminDb, 'posts', 'pub-valid', 'editorial', 'meta')));
  });

  it('allows public reads only on published /public_notifications and denies all client writes', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'public_notifications', 'pub-n1'), {
        published: true,
        type: 'security_alert',
        titleAr: 'تنبيه أمني',
        titleEn: 'Security Alert',
        bodyAr: 'تحققي من أمان حسابك.',
        bodyEn: 'Check your account security.',
        createdAt: Timestamp.now(),
      });
      await setDoc(doc(db, 'public_notifications', 'priv-n2'), {
        published: false,
        type: 'announcement',
        titleEn: 'Unpublished',
        createdAt: Timestamp.now(),
      });
    });

    await seedAdminRole('sa-1', 'super_admin', true);
    const anonDb = testEnv.unauthenticatedContext().firestore();
    const superDb = staffCtx('sa-1', 'super_admin', true).firestore();

    await assertSucceeds(getDoc(doc(anonDb, 'public_notifications', 'pub-n1')));
    await assertSucceeds(getDocs(query(
      collection(anonDb, 'public_notifications'),
      where('published', '==', true),
    )));
    await assertFails(getDoc(doc(anonDb, 'public_notifications', 'priv-n2')));
    await assertFails(getDocs(collection(anonDb, 'public_notifications')));

    // ZERO direct client writes even for super_admin
    await assertFails(setDoc(doc(superDb, 'public_notifications', 'forged'), { published: true }));
    await assertFails(updateDoc(doc(superDb, 'public_notifications', 'pub-n1'), { titleEn: 'Hijack' }));
    await assertFails(deleteDoc(doc(superDb, 'public_notifications', 'pub-n1')));
  });
});
