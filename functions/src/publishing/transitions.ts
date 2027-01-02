import type { AdminRole, PostStatus } from '../types/models';

export const ALLOWED_TRANSITIONS: Readonly<
  Record<PostStatus, readonly PostStatus[]>
> = {
  draft: ['in_review', 'scheduled', 'published', 'archived'],
  in_review: ['draft', 'scheduled', 'published', 'archived'],
  scheduled: ['draft', 'published', 'archived'],
  published: ['draft', 'archived'],
  archived: ['draft'],
};

const ADMIN_OR_SUPER: readonly AdminRole[] = ['admin', 'super_admin'];
const EDITORIAL_STAFF: readonly AdminRole[] = [
  'editor',
  'admin',
  'super_admin',
];

/**
 * Role restrictions for post lifecycle transitions.
 * Editors may only move draft -> in_review. Publishing, scheduling,
 * unpublishing, archiving, and restoring require admin or super_admin.
 */
export function allowedRolesForTransition(
  from: PostStatus,
  to: PostStatus,
): readonly AdminRole[] {
  if (from === 'draft' && to === 'in_review') {
    return EDITORIAL_STAFF;
  }
  return ADMIN_OR_SUPER;
}

export function isValidTransition(from: PostStatus, to: PostStatus): boolean {
  if (from === to) return false;
  return ALLOWED_TRANSITIONS[from].includes(to);
}

export function canRoleExecuteTransition(
  from: PostStatus,
  to: PostStatus,
  role: AdminRole,
): boolean {
  if (!isValidTransition(from, to)) return false;
  return allowedRolesForTransition(from, to).includes(role);
}

export function assertValidTransition(
  from: PostStatus,
  to: PostStatus,
  role: AdminRole,
): void {
  if (!isValidTransition(from, to)) {
    throw new Error(`Invalid post status transition: ${from} -> ${to}`);
  }
  if (!canRoleExecuteTransition(from, to, role)) {
    throw new Error(
      `Role '${role}' is not permitted to transition post from '${from}' to '${to}'`,
    );
  }
}

export function canDeletePost(status: PostStatus, role: AdminRole): boolean {
  return status === 'archived' && ADMIN_OR_SUPER.includes(role);
}
