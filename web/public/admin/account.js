import { tr } from './i18n.js';
export function setupAccount(api, message) {
  const $ = (id) => document.getElementById(id);
  const dialog = $('account'),
    form = $('security'),
    next = $('nextPassword'),
    verify = $('verify'),
    submit = $('applySecurity');
  const tabs = dialog.querySelectorAll('[data-account]');
  let active = false,
    action,
    sending = false;
  function clear() {
    form.reset();
    $('showPassword').onchange();
    $('qr').removeAttribute('src');
    $('codes').textContent = $('manualKey').textContent = $('securityError').textContent = '';
    next.oninput();
  }
  function select(mode) {
    clear();
    for (const tab of tabs) tab.setAttribute('aria-pressed', String(tab.dataset.account === mode));
    action = mode === 'factor' ? (active ? 'disable' : 'enroll') : mode;
    $('newFields').hidden = action !== 'password';
    next.disabled = $('repeatPassword').disabled = $('newFields').hidden;
    $('pair').hidden = true;
    $('verifyLabel').hidden = !active;
    verify.required = active;
    $('verifyTitle').textContent = tr('رمز التطبيق أو رمز الاسترداد');
    $('factorStatus').textContent = tr(active ? 'المصادقة الثنائية مفعلة' : 'المصادقة الثنائية غير مفعلة');
    $('securityHint').textContent = tr(
      action === 'logout-all'
        ? 'سيتم تسجيل خروجك من هذا الجهاز أيضًا.'
        : action === 'enroll'
          ? 'أكّد كلمة المرور لربط تطبيق المصادقة.'
          : 'ستُغلق الجلسات الأخرى بعد الحفظ.',
    );
    submit.textContent = tr(
      {
        password: 'تغيير كلمة المرور',
        enroll: 'عرض رمز الربط',
        disable: 'تعطيل المصادقة الثنائية',
        'logout-all': 'الخروج من كل الأجهزة',
      }[action],
    );
  }
  $('settings').onclick = async () => {
    try {
      const status = await api('status');
      if (!status.logged) return location.reload();
      active = status.twoFactor;
      $('recovery').hidden = true;
      form.hidden = $('accountTabs').hidden = $('closeAccount').hidden = false;
      select('password');
      dialog.showModal();
    } catch (e) {
      message(e.message);
    }
  };
  for (const tab of tabs) tab.onclick = () => select(tab.dataset.account);
  $('closeAccount').onclick = $('savedCodes').onclick = () => dialog.close();
  dialog.oncancel = (e) => {
    if (sending || !$('recovery').hidden) e.preventDefault();
  };
  dialog.onclose = clear;
  $('showPassword').onchange = () => {
    for (const id of ['current', 'nextPassword', 'repeatPassword'])
      $(id).type = $('showPassword').checked ? 'text' : 'password';
  };
  next.oninput = () => {
    const p = next.value;
    const score = !p
      ? 0
      : p.length < 14 || new Set(p).size < 6 || /^(.{1,64})\1+$/u.test(p)
        ? 1
        : p.length < 16
          ? 2
          : p.length < 20
            ? 3
            : 4;
    $('strength').value = score;
    $('rating').textContent = tr(['14 حرفًا على الأقل', 'ضعيفة', 'متوسطة', 'جيدة', 'قوية'][score]);
  };
  form.onsubmit = async (e) => {
    e.preventDefault();
    if (sending) return;
    const error = $('securityError');
    error.textContent = '';
    if (action === 'password' && next.value !== $('repeatPassword').value) {
      error.textContent = tr('كلمتا المرور غير متطابقتين');
      return;
    }
    sending = true;
    dialog.inert = true;
    try {
      const result = await api(action, { password: $('current').value, next: next.value, code: verify.value.trim() });
      if (action === 'logout-all') return location.reload();
      if (action === 'enroll') {
        action = 'enable';
        $('qr').src = result.image;
        $('manualKey').textContent = result.secret;
        $('pair').hidden = $('verifyLabel').hidden = false;
        $('verifyTitle').textContent = tr('رمز التطبيق المكوّن من 6 أرقام');
        verify.required = true;
        submit.textContent = tr('تفعيل المصادقة الثنائية');
        $('securityHint').textContent = tr('ستُغلق الجلسات الأخرى بعد الحفظ.');
        return;
      }
      if (result.codes) {
        clear();
        form.hidden = $('accountTabs').hidden = $('closeAccount').hidden = true;
        $('factorStatus').textContent = tr('المصادقة الثنائية مفعلة');
        $('codes').textContent = result.codes.join('\n');
        $('recovery').hidden = false;
      } else {
        dialog.close();
        message(tr('تم تحديث إعدادات الحساب'));
      }
    } catch (e) {
      error.textContent = e.message;
      verify.value = '';
    } finally {
      sending = false;
      dialog.inert = false;
      if (!$('pair').hidden) verify.focus();
    }
  };
}
