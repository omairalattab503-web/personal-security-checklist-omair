import { getApps, initializeApp, type FirebaseApp } from 'firebase/app';
import {
  connectAuthEmulator,
  getAuth,
  onAuthStateChanged,
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type Auth,
} from 'firebase/auth';
import {
  collection,
  connectFirestoreEmulator,
  getDocs,
  getFirestore,
  limit,
  orderBy,
  query,
  where,
  type Firestore,
} from 'firebase/firestore';
import {
  connectFunctionsEmulator,
  getFunctions,
  httpsCallable,
  type Functions,
} from 'firebase/functions';
import type {
  AdminProfile,
  AuthUserSnapshot,
  CloudinaryUsageSummary,
  DashboardStats,
  PortalBackend,
  RecentPostSummary,
} from './portalBackend';

const USE_EMULATOR = import.meta.env.VITE_USE_FIREBASE_EMULATOR === 'true';
const FUNCTIONS_REGION = import.meta.env.VITE_FUNCTIONS_REGION || 'me-central1';

// Public Firebase Web SDK config ONLY — never admin secrets or Cloudinary API secrets.
const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || (USE_EMULATOR ? 'demo-emulator-api-key' : ''),
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'cyberelle-security.firebaseapp.com',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'cyberelle-security',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || (USE_EMULATOR ? '1:573531028027:web:emulator' : ''),
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '573531028027',
};

let cachedApp: FirebaseApp | null = null;
let emulatorsConnected = false;

function ensureFirebase(): { auth: Auth; db: Firestore; functions: Functions } {
  if (!cachedApp) {
    cachedApp = getApps().length > 0 ? getApps()[0] : initializeApp(firebaseConfig);
  }
  const auth = getAuth(cachedApp);
  const db = getFirestore(cachedApp);
  const functions = getFunctions(cachedApp, FUNCTIONS_REGION);

  if (USE_EMULATOR && !emulatorsConnected) {
    connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
    connectFirestoreEmulator(db, '127.0.0.1', 8080);
    connectFunctionsEmulator(functions, '127.0.0.1', 5001);
    emulatorsConnected = true;
  }

  return { auth, db, functions };
}

export class FirebasePortalBackend implements PortalBackend {
  private readonly auth: Auth;
  private readonly db: Firestore;
  private readonly functions: Functions;

  constructor() {
    const services = ensureFirebase();
    this.auth = services.auth;
    this.db = services.db;
    this.functions = services.functions;
  }

  subscribeAuthState(cb: (user: AuthUserSnapshot | null) => void): () => void {
    return onAuthStateChanged(this.auth, (user) => {
      if (!user) {
        cb(null);
        return;
      }
      cb({
        uid: user.uid,
        email: user.email,
        emailVerified: user.emailVerified,
        displayName: user.displayName,
      });
    });
  }

  async signInWithEmail(email: string, password: string): Promise<AuthUserSnapshot> {
    const cred = await signInWithEmailAndPassword(this.auth, email.trim(), password);
    return {
      uid: cred.user.uid,
      email: cred.user.email,
      emailVerified: cred.user.emailVerified,
      displayName: cred.user.displayName,
    };
  }

  async sendPasswordReset(email: string): Promise<void> {
    await sendPasswordResetEmail(this.auth, email.trim());
  }

  async refreshIdToken(): Promise<void> {
    if (this.auth.currentUser) {
      await this.auth.currentUser.getIdToken(true);
    }
  }

  async signOut(): Promise<void> {
    await firebaseSignOut(this.auth);
  }

  async getAdminProfile(): Promise<AdminProfile> {
    const fn = httpsCallable<undefined, AdminProfile>(this.functions, 'getAdminProfile');
    const res = await fn();
    return res.data;
  }

  async getDashboardStats(): Promise<DashboardStats> {
    const fn = httpsCallable<undefined, DashboardStats>(this.functions, 'getDashboardStats');
    const res = await fn();
    return res.data;
  }

  /**
   * Read-only query matching Firestore Rules on `/posts`:
   * `status == 'published' && visibility == 'public'`.
   */
  async getRecentPublishedPosts(): Promise<RecentPostSummary[]> {
    const q = query(
      collection(this.db, 'posts'),
      where('status', '==', 'published'),
      where('visibility', '==', 'public'),
      orderBy('publishedAt', 'desc'),
      limit(5),
    );
    const snap = await getDocs(q);
    return snap.docs.map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        titleAr: String(d.titleAr ?? ''),
        titleEn: String(d.titleEn ?? ''),
        categoryId: String(d.categoryId ?? ''),
        publishedAt: d.publishedAt?.toDate?.()?.toISOString?.() ?? null,
        featured: d.featured === true,
      };
    });
  }

  async getCloudinaryUsage(): Promise<CloudinaryUsageSummary> {
    const fn = httpsCallable<undefined, CloudinaryUsageSummary>(
      this.functions,
      'getCloudinaryUsage',
    );
    const res = await fn();
    return res.data;
  }
}

export const isEmulatorMode = USE_EMULATOR;
export const isFirebaseConfigured =
  USE_EMULATOR ||
  (Boolean(firebaseConfig.apiKey) && Boolean(firebaseConfig.appId));
