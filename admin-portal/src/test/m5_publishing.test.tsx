import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it } from 'vitest';
import { App } from '../App';
import { createMockBackend } from './mockBackend';

describe('Phase 04 M5 — Dynamic Content Publishing UI, Preview, Versions & Taxonomy', () => {
  beforeEach(() => {
    window.localStorage.clear();
    window.history.replaceState({}, '', '/posts');
  });

  it('lists posts with filtering and honest empty state when search finds no match', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
    });
    render(<App backend={backend} />);

    expect(await screen.findByText(/كيف تحمين حساباتك بخطوتين/i)).toBeInTheDocument();

    const search = screen.getByRole('searchbox');
    await user.type(search, 'zzznonexistent');
    expect(await screen.findByText(/لا توجد منشورات مطابقة/i)).toBeInTheDocument();
  });

  it('enforces role-gated actions in PostEditor (editor submits for review, cannot publish/archive)', async () => {
    window.history.replaceState({}, '', '/posts/post-1');
    const backend = createMockBackend({
      initialUser: {
        uid: 'ed1',
        email: 'editor@cyberelle.org',
        emailVerified: true,
        displayName: 'Sara Editor',
      },
      profile: { uid: 'ed1', role: 'editor', displayName: 'Sara Editor' },
    });
    render(<App backend={backend} />);

    expect(await screen.findByRole('button', { name: /إرسال للمراجعة/i })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /نشر الآن/i })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /أرشفة/i })).not.toBeInTheDocument();
  });

  it('creates a security alert with XSS-safe mobile preview across AR/EN & Dark/Light toggles', async () => {
    const user = userEvent.setup();
    window.history.replaceState({}, '', '/posts/new');
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair Admin',
      },
    });
    render(<App backend={backend} />);

    const titleAr = await screen.findByLabelText(/العنوان بالعربية/i);
    const xssTitle = 'تنبيه <script>window.__m5xss=1</script>';
    await user.type(titleAr, xssTitle);
    const slugInput = screen.getByLabelText(/المعرّف النصي/i);
    await user.type(slugInput, 'urgent-m5-alert');

    await user.click(screen.getByRole('tab', { name: /معاينة الهاتف/i }));
    expect(await screen.findByText(xssTitle)).toBeInTheDocument();
    expect((window as unknown as { __m5xss?: number }).__m5xss).toBeUndefined();

    // Toggle preview light/EN
    await user.click(screen.getByRole('button', { name: /instaLight/i }));
    await user.click(screen.getByRole('button', { name: /الإنجليزية \(LTR\)/i }));
    expect(document.querySelector('[data-preview-theme="light"]')).toBeInTheDocument();

    // Switch back and save draft
    await user.click(screen.getByRole('tab', { name: /المحتوى والبيانات/i }));
    await user.click(screen.getByRole('button', { name: /إنشاء مسودة/i }));
    await waitFor(() => expect(backend.createPostSpy).toHaveBeenCalledTimes(1));
  });

  it('supports Admin publishing, version history tab & restore confirmation', async () => {
    const user = userEvent.setup();
    window.history.replaceState({}, '', '/posts/post-1');
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair Admin',
      },
    });
    render(<App backend={backend} />);

    await screen.findByRole('button', { name: /نشر الآن/i });
    await user.click(screen.getByRole('tab', { name: /الإصدارات والتدقيق/i }));
    expect(await screen.findByText('v1')).toBeInTheDocument();
    expect(screen.getByText(/Initial draft created/i)).toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: /استعادة/i }));
    expect(await screen.findByText(/استعادة المحتوى من الإصدار v1؟/i)).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: /إلغاء/i }));

    // Admin can publish
    await user.click(screen.getByRole('button', { name: /نشر الآن/i }));
    expect(await screen.findByText(/نشر هذا المحتوى للجمهور؟/i)).toBeInTheDocument();
    const publishBtns = screen.getAllByRole('button', { name: /نشر الآن/i });
    await user.click(publishBtns[publishBtns.length - 1]);
    await waitFor(() => expect(backend.transitionSpy).toHaveBeenCalledWith(
      expect.objectContaining({ postId: 'post-1', targetStatus: 'published' }),
    ));
  });

  it('renders categories (read-only for editor) and tags with in-use delete protection', async () => {
    const user = userEvent.setup();
    window.history.replaceState({}, '', '/categories');
    const backend = createMockBackend({
      initialUser: {
        uid: 'ed1',
        email: 'editor@cyberelle.org',
        emailVerified: true,
        displayName: 'Sara Editor',
      },
      profile: { uid: 'ed1', role: 'editor', displayName: 'Sara Editor' },
    });
    render(<App backend={backend} />);
    expect(await screen.findByText(/حماية الحسابات/i)).toBeInTheDocument();
    expect(screen.getByText(/التعديل محصور بالمدير والمدير الأعلى/i)).toBeInTheDocument();

    // Admin deleting in-use tag surfaces backend error honestly
    window.history.replaceState({}, '', '/tags');
    const adminBackend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair Admin',
      },
    });
    render(<App backend={adminBackend} />);
    expect(await screen.findByText(/المصادقة الثنائية/i)).toBeInTheDocument();
    const delBtns = screen.getAllByRole('button', { name: /^حذف$/i });
    await user.click(delBtns[0]);
    expect(await screen.findByText(/حذف الوسم؟/i)).toBeInTheDocument();
    const confirmDelBtns = screen.getAllByRole('button', { name: /^حذف$/i });
    await user.click(confirmDelBtns[confirmDelBtns.length - 1]);
    expect(await screen.findByRole('alert')).toHaveTextContent(/still referenced/i);
  });
});
