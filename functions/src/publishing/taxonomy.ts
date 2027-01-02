import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { writeActivityLog } from '../audit/log';
import type { VerifiedStaffActor } from '../auth/rbac';
import {
  deleteTagInputSchema,
  upsertCategoryInputSchema,
  toggleCategoryInputSchema,
  upsertTagInputSchema,
} from '../validation/schemas';

export interface SerializedCategory {
  id: string;
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  iconKey: string;
  accentColorKey: string;
  sortOrder: number;
  active: boolean;
  postCount: number;
  createdAt: string | null;
  updatedAt: string | null;
}

export interface SerializedTag {
  id: string;
  slug: string;
  nameAr: string;
  nameEn: string;
  active: boolean;
  postCount: number;
  createdAt: string | null;
  updatedAt: string | null;
}

export async function listCategoriesService(
  db: Firestore,
): Promise<{ categories: SerializedCategory[] }> {
  const snap = await db
    .collection('categories')
    .orderBy('sortOrder', 'asc')
    .limit(100)
    .get();
  return {
    categories: snap.docs.map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        slug: String(d.slug ?? doc.id),
        nameAr: String(d.nameAr ?? ''),
        nameEn: String(d.nameEn ?? ''),
        descriptionAr: String(d.descriptionAr ?? ''),
        descriptionEn: String(d.descriptionEn ?? ''),
        iconKey: String(d.iconKey ?? 'shield'),
        accentColorKey: String(d.accentColorKey ?? 'info'),
        sortOrder: Number(d.sortOrder ?? 100),
        active: d.active === true,
        postCount: Number(d.postCount ?? 0),
        createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
        updatedAt: d.updatedAt?.toDate?.()?.toISOString?.() ?? null,
      };
    }),
  };
}

export async function upsertCategoryService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ categoryId: string; created: boolean }> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can manage categories.',
    );
  }

  const parsed = upsertCategoryInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid category payload.');
  }
  const { categoryId: inputId, ...fields } = parsed.data;
  const targetId = inputId ?? fields.slug;

  const slugSnap = await db
    .collection('categories')
    .where('slug', '==', fields.slug)
    .limit(2)
    .get();
  for (const doc of slugSnap.docs) {
    if (doc.id !== targetId) {
      throw new HttpsError(
        'already-exists',
        `Category slug '${fields.slug}' is already in use.`,
      );
    }
  }

  const ref = db.collection('categories').doc(targetId);
  const existing = await ref.get();
  const created = !existing.exists;

  await ref.set(
    {
      schemaVersion: 1,
      ...fields,
      postCount: existing.exists ? Number(existing.data()?.postCount ?? 0) : 0,
      createdAt: existing.exists
        ? existing.data()?.createdAt ?? FieldValue.serverTimestamp()
        : FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: created ? 'category.create' : 'category.update',
    targetType: 'categories',
    targetId,
    summary: `${created ? 'Created' : 'Updated'} category '${fields.nameEn}'`,
    diffKeys: Object.keys(fields),
  });

  return { categoryId: targetId, created };
}

export async function toggleCategoryActiveService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ categoryId: string; active: boolean }> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can toggle categories.',
    );
  }

  const parsed = toggleCategoryInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid category toggle payload.');
  }
  const { categoryId, active } = parsed.data;
  const ref = db.collection('categories').doc(categoryId);
  const snap = await ref.get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Category not found.');
  }

  await ref.update({
    active,
    updatedAt: FieldValue.serverTimestamp(),
  });

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'category.toggle',
    targetType: 'categories',
    targetId: categoryId,
    summary: `${active ? 'Activated' : 'Deactivated'} category '${categoryId}'`,
    diffKeys: ['active'],
  });

  return { categoryId, active };
}

export async function listTagsService(
  db: Firestore,
): Promise<{ tags: SerializedTag[] }> {
  const snap = await db
    .collection('tags')
    .orderBy('nameEn', 'asc')
    .limit(200)
    .get();
  return {
    tags: snap.docs.map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        slug: String(d.slug ?? doc.id),
        nameAr: String(d.nameAr ?? ''),
        nameEn: String(d.nameEn ?? ''),
        active: d.active === true,
        postCount: Number(d.postCount ?? 0),
        createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
        updatedAt: d.updatedAt?.toDate?.()?.toISOString?.() ?? null,
      };
    }),
  };
}

export async function upsertTagService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ tagId: string; created: boolean }> {
  const parsed = upsertTagInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid tag payload.');
  }
  const { tagId: inputId, ...fields } = parsed.data;
  const targetId = inputId ?? fields.slug;

  const slugSnap = await db
    .collection('tags')
    .where('slug', '==', fields.slug)
    .limit(2)
    .get();
  for (const doc of slugSnap.docs) {
    if (doc.id !== targetId) {
      throw new HttpsError(
        'already-exists',
        `Tag slug '${fields.slug}' is already in use.`,
      );
    }
  }

  const ref = db.collection('tags').doc(targetId);
  const existing = await ref.get();
  const created = !existing.exists;

  await ref.set(
    {
      schemaVersion: 1,
      ...fields,
      postCount: existing.exists ? Number(existing.data()?.postCount ?? 0) : 0,
      createdAt: existing.exists
        ? existing.data()?.createdAt ?? FieldValue.serverTimestamp()
        : FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: created ? 'tag.create' : 'tag.update',
    targetType: 'tags',
    targetId,
    summary: `${created ? 'Created' : 'Updated'} tag '${fields.nameEn}'`,
    diffKeys: Object.keys(fields),
  });

  return { tagId: targetId, created };
}

export async function deleteTagService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ tagId: string; deleted: true }> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can delete tags.',
    );
  }

  const parsed = deleteTagInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid delete tag payload.');
  }
  const { tagId } = parsed.data;
  const ref = db.collection('tags').doc(tagId);
  const snap = await ref.get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Tag not found.');
  }

  const inUseSnap = await db
    .collection('posts')
    .where('tagIds', 'array-contains', tagId)
    .limit(5)
    .get();
  if (!inUseSnap.empty) {
    throw new HttpsError(
      'failed-precondition',
      `Cannot delete tag '${tagId}': still referenced by ${inUseSnap.size}+ post(s).`,
      { code: 'TAG_IN_USE', referencingPostIds: inUseSnap.docs.map((d) => d.id) },
    );
  }

  await ref.delete();
  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'tag.delete',
    targetType: 'tags',
    targetId: tagId,
    summary: `Deleted unused tag '${tagId}'`,
    diffKeys: ['deleted'],
  });

  return { tagId, deleted: true };
}
