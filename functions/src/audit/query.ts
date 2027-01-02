import { Timestamp, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import type { VerifiedStaffActor } from '../auth/rbac';
import { listActivityLogsSchema } from '../validation/schemas';
import { redactSensitiveData } from './log';

export type AuditSeverity = 'info' | 'warning' | 'critical';

export function deriveAuditSeverity(action: string): AuditSeverity {
  const a = action.toLowerCase();
  if (
    a.includes('revoke') ||
    a.includes('delete') ||
    a.includes('rejected') ||
    a.includes('failed')
  ) {
    return 'critical';
  }
  if (
    a.includes('retry') ||
    a.includes('settings.update') ||
    a.includes('role.assign') ||
    a.includes('role.set') ||
    a.includes('cleanup') ||
    a.includes('restore')
  ) {
    return 'warning';
  }
  return 'info';
}

function matchesCategory(action: string, category: string): boolean {
  const a = action.toLowerCase();
  switch (category) {
    case 'posts':
      return (
        a.startsWith('post.') ||
        a.startsWith('category.') ||
        a.startsWith('tag.') ||
        a.startsWith('scheduler.')
      );
    case 'media':
      return a.startsWith('media.');
    case 'notifications':
      return a.startsWith('notifications.');
    case 'roles':
      return a.startsWith('role.');
    case 'settings':
      return a.startsWith('settings.');
    case 'platform':
      return a.startsWith('platform.');
    default:
      return true;
  }
}

export async function listActivityLogsService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown = {},
) {
  const parsed = listActivityLogsSchema.safeParse(rawInput ?? {});
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid activity log filter.');
  }
  const { limit, cursorId, category, actorUid, dateFromIso, dateToIso, search } =
    parsed.data;

  const isAdmin = actor.role === 'admin' || actor.role === 'super_admin';
  if (!isAdmin && actorUid && actorUid !== actor.uid) {
    throw new HttpsError(
      'permission-denied',
      'Editors may only inspect their own activity logs.',
    );
  }

  const effectiveActorUid = isAdmin ? actorUid : actor.uid;
  const hasPostFilter = Boolean(
    category || effectiveActorUid || dateFromIso || dateToIso || search,
  );

  let query = db
    .collection('admin_activity_logs')
    .orderBy('createdAt', 'desc')
    .limit(hasPostFilter ? 150 : limit + 1);

  if (cursorId && !hasPostFilter) {
    const cursorSnap = await db
      .collection('admin_activity_logs')
      .doc(cursorId)
      .get();
    if (cursorSnap.exists) {
      query = query.startAfter(cursorSnap);
    }
  }

  const snap = await query.get();
  const fromMs = dateFromIso ? Date.parse(dateFromIso) : null;
  const toMs = dateToIso ? Date.parse(dateToIso) : null;
  const term = search?.trim().toLowerCase() ?? '';

  let logs = snap.docs.map((doc) => {
    const d = redactSensitiveData(doc.data()) as Record<string, unknown>;
    const action = String(d.action ?? '');
    const createdAtRaw = doc.data().createdAt as Timestamp | undefined;
    const createdAtMs = createdAtRaw?.toMillis?.() ?? 0;
    const createdAt = createdAtRaw?.toDate?.()?.toISOString?.() ?? null;
    return {
      id: doc.id,
      actorUid: String(d.actorUid ?? ''),
      actorRole: String(d.actorRole ?? 'system'),
      action,
      severity: deriveAuditSeverity(action),
      targetType: String(d.targetType ?? ''),
      targetId: String(d.targetId ?? ''),
      summary: String(d.summary ?? ''),
      diffKeys: Array.isArray(d.diffKeys) ? d.diffKeys.map(String) : [],
      createdAt,
      _ms: createdAtMs,
    };
  });

  if (effectiveActorUid) {
    logs = logs.filter((l) => l.actorUid === effectiveActorUid);
  }
  if (category) {
    logs = logs.filter((l) => matchesCategory(l.action, category));
  }
  if (fromMs !== null && Number.isFinite(fromMs)) {
    logs = logs.filter((l) => l._ms >= fromMs);
  }
  if (toMs !== null && Number.isFinite(toMs)) {
    logs = logs.filter((l) => l._ms <= toMs);
  }
  if (term) {
    logs = logs.filter((l) => {
      const hay =
        `${l.action} ${l.targetType} ${l.targetId} ${l.summary} ${l.actorRole}`.toLowerCase();
      return hay.includes(term);
    });
  }

  const hasMore = logs.length > limit;
  const page = (hasMore ? logs.slice(0, limit) : logs).map(
    ({ _ms: _ignored, ...rest }) => rest,
  );
  const nextCursorId = hasMore ? page[page.length - 1]?.id ?? null : null;

  return {
    logs: page,
    nextCursorId,
  };
}
