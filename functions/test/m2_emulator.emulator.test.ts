import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import {
  requireActiveRole,
  revokeAdminRoleService,
  setAdminRoleService,
} from '../src/auth/rbac';
import {
  getDashboardStatsService,
  seedDefaultCategoriesService,
  updatePlatformSettingsService,
} from '../src/services/platform';
import { CUSTOM_CLAIM_ROLE_KEY } from '../src/types/models';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator =
  Boolean(process.env.FIRESTORE_EMULATOR_HOST) &&
  Boolean(process.env.FIREBASE_AUTH_EMULATOR_HOST);

if (!hasEmulator) {
  describe('Phase 04 M2 — Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm2-emulator-test');
  const auth = getAuth(app);
  const db = getFirestore(app);

  async function clearFirestore() {
    const host = process.env.FIRESTORE_EMULATOR_HOST!;
    await fetch(
      `http://${host}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`,
      { method: 'DELETE' },
    );
  }

  async function clearAuth() {
    const host = process.env.FIREBASE_AUTH_EMULATOR_HOST!;
    await fetch(
      `http://${host}/emulator/v1/projects/${PROJECT_ID}/accounts`,
      { method: 'DELETE' },
    );
  }

  before(async () => {
    await clearFirestore();
    await clearAuth();
  });

  after(async () => {
    await clearFirestore();
    await clearAuth();
    await deleteApp(app);
  });

  describe('Phase 04 M2 — Live Emulator RBAC & Platform Services', () => {
    it('assigns roles, enforces last-super-admin protection, revokes tokens, and logs audits', async () => {
      const superUser = await auth.createUser({
        uid: 'super-1',
        email: 'super1@cyberelle.test',
        emailVerified: true,
        displayName: 'Owner',
      });
      const editorUser = await auth.createUser({
        uid: 'editor-1',
        email: 'editor1@cyberelle.test',
        emailVerified: true,
        displayName: 'Sara',
      });
      const unverifiedUser = await auth.createUser({
        uid: 'unver-1',
        email: 'unver1@cyberelle.test',
        emailVerified: false,
      });

      // Seed first active super_admin manually (simulates bootstrap script)
      await db.collection('admin_roles').doc(superUser.uid).set({
        schemaVersion: 1,
        uid: superUser.uid,
        role: 'super_admin',
        active: true,
        displayName: 'Owner',
        assignedByUid: 'bootstrap-cli',
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
        revokedAt: null,
      });
      await auth.setCustomUserClaims(superUser.uid, {
        [CUSTOM_CLAIM_ROLE_KEY]: 'super_admin',
      });

      // Dual-layer check passes for active verified super_admin
      const superActor = await requireActiveRole(
        {
          uid: superUser.uid,
          token: { email_verified: true, [CUSTOM_CLAIM_ROLE_KEY]: 'super_admin' },
        },
        db,
        ['super_admin'],
      );
      assert.equal(superActor.role, 'super_admin');

      // Cannot revoke own access (self-revocation guard runs before transaction)
      await assert.rejects(
        () =>
          revokeAdminRoleService(auth, db, superActor, {
            targetUid: superUser.uid,
            reason: 'self test',
          }),
        /own access/i,
      );

      // Cannot assign role to unverified user
      await assert.rejects(
        () =>
          setAdminRoleService(auth, db, superActor, {
            targetUid: unverifiedUser.uid,
            role: 'editor',
            displayName: 'Unverified',
          }),
        /verified email/i,
      );

      // Assign editor role successfully
      const assigned = await setAdminRoleService(auth, db, superActor, {
        targetUid: editorUser.uid,
        role: 'editor',
        displayName: 'Sara Editor',
      });
      assert.equal(assigned.role, 'editor');

      const refreshedEditor = await auth.getUser(editorUser.uid);
      assert.equal(refreshedEditor.customClaims?.[CUSTOM_CLAIM_ROLE_KEY], 'editor');

      // Editor passes editor check, fails super_admin check
      const editorActor = await requireActiveRole(
        {
          uid: editorUser.uid,
          token: { email_verified: true, [CUSTOM_CLAIM_ROLE_KEY]: 'editor' },
        },
        db,
        ['editor', 'admin', 'super_admin'],
      );
      await assert.rejects(
        () =>
          setAdminRoleService(auth, db, editorActor, {
            targetUid: editorUser.uid,
            role: 'super_admin',
            displayName: 'Self Escalate',
          }),
        /Only super_admin/i,
      );

      // Revoke editor role — clears claim and blocks even a stale cached token claim
      await revokeAdminRoleService(auth, db, superActor, {
        targetUid: editorUser.uid,
        reason: 'Role ended',
      });
      const revokedUser = await auth.getUser(editorUser.uid);
      assert.equal(revokedUser.customClaims?.[CUSTOM_CLAIM_ROLE_KEY], undefined);

      await assert.rejects(
        () =>
          requireActiveRole(
            {
              uid: editorUser.uid,
              token: { email_verified: true, [CUSTOM_CLAIM_ROLE_KEY]: 'editor' },
            },
            db,
            ['editor', 'admin', 'super_admin'],
          ),
        /inactive|out of sync|revoked/i,
      );
    });

    it('seeds 10 bilingual categories idempotently, updates settings, and aggregates honest stats', async () => {
      const superActor = {
        uid: 'super-1',
        role: 'super_admin' as const,
        displayName: 'Owner',
      };

      const firstSeed = await seedDefaultCategoriesService(db, superActor);
      assert.equal(firstSeed.createdCategories, 10);
      assert.equal(firstSeed.seededSettings, true);

      // Re-run must be idempotent
      const secondSeed = await seedDefaultCategoriesService(db, superActor);
      assert.equal(secondSeed.createdCategories, 0);
      assert.equal(secondSeed.seededSettings, false);

      // Update settings within free-plan ceiling
      const updated = await updatePlatformSettingsService(db, superActor, {
        maxImageBytes: 6 * 1024 * 1024,
        featuredPostLimit: 4,
      });
      assert.deepEqual(updated.updatedKeys, ['featuredPostLimit', 'maxImageBytes']);

      // Seed 1 published post and check honest count aggregation
      await db.collection('posts').doc('p1').set({
        status: 'published',
        visibility: 'public',
        titleAr: 'اختبار',
        titleEn: 'Test',
      });

      const adminStats = await getDashboardStatsService(db, true);
      assert.equal(adminStats.postsPublished, 1);
      assert.equal(adminStats.categoriesCount, 10);
      assert.equal(adminStats.usersCount, 0);
      assert.ok(adminStats.recentLogs.length >= 2);

      // Editor stats omit users count & audit logs
      const editorStats = await getDashboardStatsService(db, false);
      assert.equal(editorStats.usersCount, 0);
      assert.equal(editorStats.recentLogs.length, 0);
    });
  });
}
