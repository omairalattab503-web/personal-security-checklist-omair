#!/usr/bin/env node
/**
 * Temporary Trusted Owner-Only CLI Utility for Text-Only Awareness Posts (M10-A)
 *
 * Security invariants:
 * - Zero hardcoded credentials, UIDs, or secrets; uses local ADC only.
 * - Defaults strictly to `--dry-run` (zero writes to Firestore).
 * - Refuses live writes unless BOTH `--apply` AND `--confirm CYBERELLE-LIVE-WRITE` are supplied.
 * - Reuses compiled `../lib/src/publishing/textCli.js` (same Zod validation & `/public_posts` projection).
 *
 * Examples:
 *   # Safe zero-write preview against local fixture:
 *   node functions/scripts/publish-text-posts.mjs --fixture functions/fixtures/awareness-posts-12.json --dry-run
 *
 *   # Live controlled write (ONLY after owner approval & rules deployment):
 *   node functions/scripts/publish-text-posts.mjs --project cyberelle-security \
 *     --fixture functions/fixtures/awareness-posts-12.json --apply --confirm CYBERELLE-LIVE-WRITE
 */

import fs from 'node:fs';
import path from 'node:path';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import {
  publishTextPostsBatch,
  validateTextPostFixture,
} from '../lib/src/publishing/textCli.js';

function parseArgs(argv) {
  const args = { dryRun: true, apply: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--apply') {
      args.apply = true;
      args.dryRun = false;
    } else if (a === '--dry-run') {
      args.dryRun = true;
      args.apply = false;
    } else if (a.startsWith('--') && i + 1 < argv.length) {
      args[a.slice(2)] = argv[++i];
    }
  }
  return args;
}

const args = parseArgs(process.argv.slice(2));
const projectId = args.project || process.env.GCLOUD_PROJECT || 'cyberelle-security';
const fixturePath = path.resolve(
  args.fixture || path.join(process.cwd(), 'functions/fixtures/awareness-posts-12.json'),
);

if (!fs.existsSync(fixturePath)) {
  console.error(`Error: fixture file not found at ${fixturePath}`);
  process.exit(1);
}

const raw = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
const validated = validateTextPostFixture(raw);

if (args.apply && args.confirm !== 'CYBERELLE-LIVE-WRITE') {
  console.error(
    'Refusing live write: pass --confirm CYBERELLE-LIVE-WRITE alongside --apply.',
  );
  process.exit(1);
}

if (args.dryRun && !process.env.FIRESTORE_EMULATOR_HOST && !args['check-remote']) {
  console.log('=== CYBERELLE TEXT POSTS DRY-RUN (OFFLINE SCHEMA PREVIEW) ===');
  console.log(`Project target: ${projectId}`);
  console.log(`Fixture: ${fixturePath}`);
  console.log(`Validated tags: ${validated.tags.length}`);
  console.log(`Validated text-only posts: ${validated.posts.length}`);
  for (const [idx, p] of validated.posts.entries()) {
    console.log(
      `  ${String(idx + 1).padStart(2, '0')}. [${p.contentType}] ${p.slug} (${p.categoryId}) — ${p.titleEn}`,
    );
  }
  console.log('Zero Firestore writes performed.');
  process.exit(0);
}

if (getApps().length === 0) {
  initializeApp({ projectId });
}

const db = getFirestore();
const result = await publishTextPostsBatch(db, raw, {
  dryRun: args.dryRun,
  actorUid: args['actor-uid'] || 'owner-cli',
  actorDisplayName: args['display-name'] || 'م. عمير العطاب',
});

console.log(JSON.stringify(result, null, 2));
