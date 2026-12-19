import { randomBytes, scryptSync, scrypt, timingSafeEqual, createHash } from 'node:crypto';
import { promisify } from 'node:util';
import { TOTP, Secret } from 'otpauth';
import QRCode from 'qrcode';
import { check } from './editor.mjs';

const derive = promisify(scrypt);
const digest = (code) => createHash('sha256').update(code).digest('hex');
const otp = (secret, host) => new TOTP({ issuer: 'NEXARYX', label: 'Admin@' + host, secret });
const invalid = 'رمز غير صالح أو مستخدم. جرّب الرمز التالي.';
function hash(password) {
  check(
    typeof password === 'string' && password.length >= 14 && password.length <= 256,
    'اختر كلمة مرور من 14 إلى 256 حرفًا',
  );
  const salt = randomBytes(32).toString('hex');
  return { salt, key: scryptSync(password, salt, 64).toString('hex') };
}
const matches = (password, auth) => timingSafeEqual(scryptSync(password, auth.salt, 64), Buffer.from(auth.key, 'hex'));

export function createAccount({ initial, persist, bootstrap, host, sessions }) {
  let auth = initial,
    pending,
    attempts = [];
  function save(next) {
    persist(next);
    auth = next;
  }
  if (bootstrap !== undefined && (!auth?.bootstrap || !matches(bootstrap, auth.bootstrap))) {
    const seed = hash(bootstrap);
    save({ ...auth, ...seed, bootstrap: seed });
  }
  function limit() {
    const now = Date.now();
    attempts = attempts.filter((t) => now - t < 60000);
    check(attempts.length < 8, 'انتظر دقيقة قبل إعادة المحاولة', 429);
    attempts.push(now);
  }
  function verifyCode(factor, code) {
    check(typeof code === 'string' && code.length <= 64, invalid, 401);
    const now = Date.now();
    if (/^\d{6}$/.test(code)) {
      const delta = otp(factor.secret, host).validate({ token: code, timestamp: now, window: 1 });
      const step = Math.floor(now / 30000) + delta;
      check(delta !== null && step > factor.step, invalid, 401);
      return { ...factor, step };
    }
    const recovery = factor.recovery.filter((item) => item !== digest(code.toLowerCase()));
    check(recovery.length < factor.recovery.length, invalid, 401);
    return { ...factor, recovery };
  }
  return {
    status: () => ({ setup: !auth, twoFactor: !!auth?.factor }),
    async action(path, input, token) {
      limit();
      if (path === 'setup') {
        check(bootstrap === undefined && !auth, 'تم إعداد الحساب', 403);
        save(hash(input.password));
        return {};
      }
      const before = auth;
      const password = input.password;
      check(before && typeof password === 'string' && password.length <= 256, 'كلمة المرور غير صحيحة', 401);
      const key = await derive(password, before.salt, 64);
      check(before === auth && timingSafeEqual(key, Buffer.from(auth.key, 'hex')), 'كلمة المرور غير صحيحة', 401);
      if (path !== 'login') check(sessions.get(token) > Date.now(), 'انتهت الجلسة. سجّل الدخول مجددًا', 401);
      let result = {};
      if (path === 'enroll') {
        check(!auth.factor, 'المصادقة الثنائية مفعلة');
        const secret = new Secret({ size: 20 }).base32;
        const image = await QRCode.toDataURL(otp(secret, host).toString(), { width: 230 });
        check(before === auth && sessions.get(token) > Date.now(), 'انتهت الجلسة. سجّل الدخول مجددًا', 401);
        pending = { secret, token, until: Date.now() + 600000 };
        attempts = [];
        return { secret, image };
      }
      let next = auth;
      if (path === 'password') {
        check(input.next !== password, 'اختر كلمة مرور مختلفة');
        next = { ...auth, ...hash(input.next) };
      }
      if (path === 'enable') {
        check(
          !auth.factor && pending?.token === token && pending.until > Date.now(),
          'انتهى إعداد المصادقة. ابدأ من جديد.',
        );
        const codes = Array.from({ length: 8 }, () => randomBytes(10).toString('hex'));
        const factor = verifyCode({ secret: pending.secret, recovery: codes.map(digest), step: -1 }, input.code);
        next = { ...auth, factor };
        result = { codes };
      } else if (auth.factor) {
        const factor = verifyCode(auth.factor, input.code);
        next = { ...next, factor: path === 'disable' ? null : factor };
      } else check(path !== 'disable', 'المصادقة الثنائية غير مفعلة');
      if (next !== auth) save(next);
      attempts = [];
      if (path !== 'login') {
        sessions.clear();
        pending = undefined;
      }
      return result;
    },
  };
}
