import type { Auth } from 'firebase-admin/auth';
import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { writeActivityLog } from '../audit/log';
import {
  ADMIN_ROLES,
  CUSTOM_CLAIM_ROLE_KEY,
  type AdminRole,
} from '../types/models';
import {
  listStaffSchema,
  revokeAdminRoleSchema,
  setAdminRoleSchema,
} from '../validation/schemas';

export interface AuthContextLike {
  uid: string;
  token: Record<string, unknown>;
}

export interface VerifiedStaffActor {
  uid: string;
  role: AdminRole;
  displayName: string;
}

export function isAdminRole(value: unknown): value is AdminRole {
  return (
    typeof value === 'string' &&
    (ADMIN_ROLES as readonly string[]).includes(value)
  );
}

/**
 * Dual-layer RBAC check:
 * 1) Verified Firebase ID token with `email_verified === true`
 * 2) Custom claim `cyberelleRole` in `allowedRoles`
 * 3) Live Firestore `/admin_roles/{uid}` document active === true AND role === claim
 *
 * Guarantees immediate revocation even before a cached 1-hour ID token expires.
 */
export async function requireActiveRole(
  auth: AuthContextLike | undefined,
  db: Firestore,
  allowedRoles: readonly AdminRole[],
): Promise<VerifiedStaffActor> {
  if (!auth || !auth.uid) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }

  if (auth.token.email_verified !== true) {
    throw new HttpsError(
      'permission-denied',
      'A verified email address is required for administrative access.',
    );
  }

  const claimRole = auth.token[CUSTOM_CLAIM_ROLE_KEY];
  if (!isAdminRole(claimRole) || !allowedRoles.includes(claimRole)) {
    throw new HttpsError(
      'permission-denied',
      'You do not have permission to perform this action.',
    );
  }

  const roleSnap = await db.collection('admin_roles').doc(auth.uid).get();
  if (!roleSnap.exists) {
    throw new HttpsError(
      'permission-denied',
      'Administrative role record is missing or revoked.',
    );
  }

  const data = roleSnap.data() ?? {};
  if (data.active !== true || data.role !== claimRole) {
    throw new HttpsError(
      'permission-denied',
      'Administrative role is inactive or out of sync.',
    );
  }

  return {
    uid: auth.uid,
    role: claimRole,
    displayName:
      typeof data.displayName === 'string' && data.displayName.length > 0
        ? data.displayName
        : 'Staff',
  };
}

export async function setAdminRoleService(
  adminAuth: Auth,
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ uid: string; role: AdminRole; active: true }> {
  if (actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only super_admin can assign or change administrative roles.',
    );
  }

  const parsed = setAdminRoleSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid role assignment payload.');
  }
  const { targetUid, role: nextRole, displayName } = parsed.data;
  const typedNextRole = nextRole as AdminRole;

  const targetUser = await adminAuth.getUser(targetUid);
  if (!targetUser.emailVerified) {
    throw new HttpsError(
      'failed-precondition',
      'Target user must have a verified email address.',
    );
  }

  await db.runTransaction(async (tx) => {
    const targetRef = db.collection('admin_roles').doc(targetUid);
    const targetSnap = await tx.get(targetRef);
    const prevData = targetSnap.exists ? targetSnap.data() : undefined;

    if (
      prevData?.active === true &&
      prevData.role === 'super_admin' &&
      typedNextRole !== 'super_admin'
    ) {
      const superAdminsSnap = await tx.get(
        db
          .collection('admin_roles')
          .where('role', '==', 'super_admin')
          .where('active', '==', true),
      );
      if (superAdminsSnap.size <= 1) {
        throw new HttpsError(
          'failed-precondition',
          'Cannot demote the last active super_admin.',
        );
      }
    }

    tx.set(
      targetRef,
      {
        schemaVersion: 1,
        uid: targetUid,
        role: typedNextRole,
        active: true,
        displayName,
        assignedByUid: actor.uid,
        createdAt: prevData?.createdAt ?? FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
        revokedAt: null,
      },
      { merge: true },
    );
  });

  const existingClaims = targetUser.customClaims ?? {};
  await adminAuth.setCustomUserClaims(targetUid, {
    ...existingClaims,
    [CUSTOM_CLAIM_ROLE_KEY]: typedNextRole,
  });

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'role.assign',
    targetType: 'admin_roles',
    targetId: targetUid,
    summary: `Assigned role ${typedNextRole} to ${displayName}`,
    diffKeys: ['role', 'active', 'displayName'],
  });

  return { uid: targetUid, role: typedNextRole, active: true };
}

export async function revokeAdminRoleService(
  adminAuth: Auth,
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ uid: string; active: false }> {
  if (actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only super_admin can revoke administrative roles.',
    );
  }

  const parsed = revokeAdminRoleSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid revocation payload.');
  }
  const { targetUid, reason } = parsed.data;

  if (targetUid === actor.uid) {
    throw new HttpsError(
      'failed-precondition',
      'Administrators cannot revoke their own access.',
    );
  }

  await db.runTransaction(async (tx) => {
    const targetRef = db.collection('admin_roles').doc(targetUid);
    const targetSnap = await tx.get(targetRef);
    if (!targetSnap.exists) {
      throw new HttpsError('not-found', 'Administrative role record not found.');
    }
    const prevData = targetSnap.data() ?? {};

    if (prevData.active === true && prevData.role === 'super_admin') {
      const superAdminsSnap = await tx.get(
        db
          .collection('admin_roles')
          .where('role', '==', 'super_admin')
          .where('active', '==', true),
      );
      if (superAdminsSnap.size <= 1) {
        throw new HttpsError(
          'failed-precondition',
          'Cannot revoke the last active super_admin.',
        );
      }
    }

    tx.update(targetRef, {
      active: false,
      revokedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      assignedByUid: actor.uid,
    });
  });

  const targetUser = await adminAuth.getUser(targetUid);
  const nextClaims = { ...(targetUser.customClaims ?? {}) };
  delete nextClaims[CUSTOM_CLAIM_ROLE_KEY];
  await adminAuth.setCustomUserClaims(targetUid, nextClaims);
  await adminAuth.revokeRefreshTokens(targetUid);

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'role.revoke',
    targetType: 'admin_roles',
    targetId: targetUid,
    summary: reason
      ? `Revoked admin role: ${reason}`
      : 'Revoked administrative role',
    diffKeys: ['active', 'revokedAt'],
  });

  return { uid: targetUid, active: false };
}

/**
 * Super-admin staff directory with last administrative activity timestamp.
 * Exposes ZERO emails, passwords, tokens, gender fields, or private user PII.
 */
export async function listStaffDirectoryService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown = {},
) {
  if (actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only super_admin can inspect the staff directory.',
    );
  }
  const parsed = listStaffSchema.safeParse(rawInput ?? {});
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid staff directory filter.');
  }
  const { role, status, search } = parsed.data;
  const snap = await db
    .collection('admin_roles')
    .orderBy('createdAt', 'desc')
    .limit(100)
    .get();

  const lastActivityByUid = new Map<string, string>();
  const logsSnap = await db
    .collection('admin_activity_logs')
    .orderBy('createdAt', 'desc')
    .limit(200)
    .get()
    .catch(() => null);
  if (logsSnap) {
    for (const logDoc of logsSnap.docs) {
      const ld = logDoc.data();
      const uid = String(ld.actorUid ?? '');
      const ts = ld.createdAt?.toDate?.()?.toISOString?.();
      if (uid && ts && !lastActivityByUid.has(uid)) {
        lastActivityByUid.set(uid, ts);
      }
    }
  }

  const term = search?.trim().toLowerCase() ?? '';
  const allRoles = snap.docs.map((doc) => {
    const d = doc.data();
    return {
      uid: doc.id,
      role: (d.role as AdminRole) ?? 'editor',
      active: d.active === true,
      displayName: String(d.displayName ?? ''),
      assignedByUid: d.assignedByUid ? String(d.assignedByUid) : null,
      createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
      updatedAt: d.updatedAt?.toDate?.()?.toISOString?.() ?? null,
      revokedAt: d.revokedAt?.toDate?.()?.toISOString?.() ?? null,
      lastActivityAt: lastActivityByUid.get(doc.id) ?? null,
    };
  });

  const activeSuperAdmins = allRoles.filter(
    (r) => r.active && r.role === 'super_admin',
  ).length;

  const roles = allRoles.filter((item) => {
    if (role && item.role !== role) return false;
    if (status === 'active' && !item.active) return false;
    if (status === 'revoked' && item.active) return false;
    if (term) {
      const hay = `${item.displayName} ${item.uid} ${item.role}`.toLowerCase();
      if (!hay.includes(term)) return false;
    }
    return true;
  });

  return {
    roles,
    summary: {
      total: allRoles.length,
      active: allRoles.filter((r) => r.active).length,
      revoked: allRoles.filter((r) => !r.active).length,
      superAdmins: activeSuperAdmins,
    },
  };
}
