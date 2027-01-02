#!/usr/bin/env node
/**
 * Controlled One-Time Super-Admin Bootstrap Script (Phase 04)
 *
 * Usage (production with local ADC — never commit service account keys!):
 *   node scripts/bootstrap-super-admin.mjs --project cyberelle-security --uid <UID> [--display-name "Owner"] [--force-add]
 *
 * Usage (local Firebase Emulator Suite):
 *   FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
 *     node scripts/bootstrap-super-admin.mjs --project cyberelle-security --uid <UID>
 *
 * Security invariants:
 * - Zero hardcoded emails, UIDs, or passwords.
 * - Requires target Firebase Auth account to have `emailVerified === true`.
 * - Refuses to overwrite or add another super_admin if one already exists unless `--force-add` is set.
 * - Writes both Auth custom claim (`cyberelleRole: 'super_admin'`) AND `/admin_roles/{uid}` AND audit log.
 */

import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

function parseArgs(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--force-add') {
      args.forceAdd = true;
    } else if (a.startsWith('--') && i + 1 < argv.length) {
      args[a.slice(2)] = argv[++i];
    }
  }
  return args;
}

const args = parseArgs(process.argv.slice(2));
const projectId = args.project || process.env.GCLOUD_PROJECT || 'cyberelle-security';
const uid = args.uid;
const displayName = (args['display-name'] || 'CYBERELLE Super Admin').slice(0, 60);
const forceAdd = Boolean(args.forceAdd);

if (!uid || !/^[A-Za-z0-9_-]{1,128}$/.test(uid)) {
  console.error('Error: provide a valid Firebase Auth UID with --uid <UID>');
  process.exit(1);
}

if (getApps().length === 0) {
  initializeApp({ projectId });
}

const auth = getAuth();
const db = getFirestore();

const existing = await db
  .collection('admin_roles')
  .where('role', '==', 'super_admin')
  .where('active', '==', true)
  .get();

if (!existing.empty && !forceAdd) {
  console.error(
    `Refusing to run: ${existing.size} active super_admin account(s) already exist. Pass --force-add to explicitly provision another.`,
  );
  process.exit(1);
}

const user = await auth.getUser(uid);
if (!user.emailVerified) {
  console.error('Refusing to grant super_admin: target account email is NOT verified.');
  process.exit(1);
}

await db.collection('admin_roles').doc(uid).set(
  {
    schemaVersion: 1,
    uid,
    role: 'super_admin',
    active: true,
    displayName,
    assignedByUid: 'bootstrap-cli',
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
    revokedAt: null,
  },
  { merge: true },
);

await auth.setCustomUserClaims(uid, {
  ...(user.customClaims ?? {}),
  cyberelleRole: 'super_admin',
});

await db.collection('admin_activity_logs').add({
  schemaVersion: 1,
  actorUid: 'bootstrap-cli',
  actorRole: 'system',
  action: 'role.bootstrap_super_admin',
  targetType: 'admin_roles',
  targetId: uid,
  summary: `Bootstrapped super_admin role for ${displayName}`,
  diffKeys: ['role', 'active', 'displayName'],
  createdAt: FieldValue.serverTimestamp(),
});

console.log(`SUCCESS: Granted super_admin role to UID=${uid} on project=${projectId}.`);
console.log('User must sign out and sign back in (or refresh ID token) for claim propagation.');
