import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import type { AdminRole } from '../types/models';

const SENSITIVE_KEY_PATTERN =
  /password|passwd|secret|token|api[_-]?key|authorization|cookie|signature|private[_-]?key|credential/i;

export function redactSensitiveData(value: unknown, depth = 0): unknown {
  if (depth > 6) return '[REDACTED_DEPTH]';
  if (value === null || value === undefined) return value;
  if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') {
    return value;
  }
  if (Array.isArray(value)) {
    return value.map((item) => redactSensitiveData(item, depth + 1));
  }
  if (typeof value === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      if (SENSITIVE_KEY_PATTERN.test(k)) {
        out[k] = '[REDACTED]';
      } else {
        out[k] = redactSensitiveData(v, depth + 1);
      }
    }
    return out;
  }
  return '[UNSUPPORTED]';
}

export interface ActivityLogInput {
  actorUid: string;
  actorRole: AdminRole | 'system';
  action: string;
  targetType: string;
  targetId: string;
  summary: string;
  diffKeys?: string[];
}

export function sanitizeSummary(summary: string): string {
  return summary.replace(/[\x00-\x1F\x7F]/g, ' ').trim().slice(0, 240);
}

export async function writeActivityLog(
  db: Firestore,
  input: ActivityLogInput,
): Promise<string> {
  const safeKeys = (input.diffKeys ?? [])
    .filter((k) => !SENSITIVE_KEY_PATTERN.test(k))
    .slice(0, 30);

  const docRef = db.collection('admin_activity_logs').doc();
  await docRef.set({
    schemaVersion: 1,
    actorUid: input.actorUid,
    actorRole: input.actorRole,
    action: input.action.slice(0, 80),
    targetType: input.targetType.slice(0, 40),
    targetId: input.targetId.slice(0, 128),
    summary: sanitizeSummary(input.summary),
    diffKeys: safeKeys,
    createdAt: FieldValue.serverTimestamp(),
  });
  return docRef.id;
}
