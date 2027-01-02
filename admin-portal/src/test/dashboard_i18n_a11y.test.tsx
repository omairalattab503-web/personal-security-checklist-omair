import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { App } from '../App';
import { createMockBackend } from './mockBackend';

describe('Phase 04 M4 — Dashboard, i18n RTL/LTR, Theme & XSS Safety', () => {
  it('renders live Firestore KPIs, Cloudinary usage alerts, and switches AR RTL <-> EN LTR & Dark <-> Light', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
      usage: {
        creditsUsed: 19.5,
        creditsLimit: 25,
        percentUsed: 78,
        alertLevel: 'warning',
        storageBytes: 400 * 1024 * 1024,
        bandwidthBytes: 1.5 * 1024 * 1024 * 1024,
        transformations: 1950,
        planName: 'Free',
        cached: false,
        fetchedAtIso: '2027-01-02T01:00:00.000Z',
      },
    });
    render(<App backend={backend} />);

    // Starts in Arabic RTL
    await screen.findByText('42');
    expect(document.documentElement.lang).toBe('ar');
    expect(document.documentElement.dir).toBe('rtl');
    expect(screen.getByText('19.5 / 25 رصيد')).toBeInTheDocument();
    expect(screen.getByText('تنبيه')).toBeInTheDocument();

    // Switch to English LTR
    await user.click(screen.getByRole('button', { name: /التبديل إلى الإنجليزية/i }));
    await waitFor(() => {
      expect(document.documentElement.lang).toBe('en');
      expect(document.documentElement.dir).toBe('ltr');
    });
    expect(screen.getByText('19.5 / 25 credits')).toBeInTheDocument();
    expect(screen.getByText('Warning')).toBeInTheDocument();

    // Toggle theme (Light <-> Dark)
    const initialTheme = document.documentElement.dataset.theme;
    await user.click(
      screen.getByRole('button', {
        name: initialTheme === 'dark' ? /Switch to light mode/i : /Switch to dark mode/i,
      }),
    );
    expect(document.documentElement.dataset.theme).not.toBe(initialTheme);
  });

  it('displays honest empty states when database has zero posts or audit logs', async () => {
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
      stats: {
        usersCount: 0,
        postsPublished: 0,
        postsDraft: 0,
        postsInReview: 0,
        postsScheduled: 0,
        postsArchived: 0,
        mediaReadyCount: 0,
        categoriesCount: 0,
        tagsCount: 0,
        recentLogs: [],
      },
      recentPosts: [],
    });
    render(<App backend={backend} />);

    expect(await screen.findByText(/لا توجد منشورات بعد/i)).toBeInTheDocument();
    expect(screen.getByText(/لا توجد منشورات منشورة بعد/i)).toBeInTheDocument();
    expect(screen.getByText(/لا يوجد نشاط مسجل بعد/i)).toBeInTheDocument();
  });

  it('renders untrusted XSS payloads safely as escaped text and shows retryable error banner on failure', async () => {
    const xssPayload = '<script>window.__xss=1</script><img src=x onerror="window.__xss=2">';
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
      stats: {
        usersCount: 1,
        postsPublished: 0,
        postsDraft: 0,
        postsInReview: 0,
        postsScheduled: 0,
        postsArchived: 0,
        mediaReadyCount: 0,
        categoriesCount: 10,
        tagsCount: 0,
        recentLogs: [
          {
            id: 'xss-log',
            actorRole: 'admin',
            action: 'post.update',
            targetType: 'posts',
            targetId: 'p1',
            summary: xssPayload,
            createdAt: '2027-01-02T01:00:00.000Z',
          },
        ],
      },
    });
    render(<App backend={backend} />);

    expect(await screen.findByText(xssPayload)).toBeInTheDocument();
    expect((window as unknown as { __xss?: number }).__xss).toBeUndefined();
    expect(document.querySelector('script[src]')).toBeNull();

    // Error state check
    const failingBackend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
      stats: new Error('network error'),
    });
    render(<App backend={failingBackend} />);
    expect(await screen.findByRole('alert')).toHaveTextContent(/تعذّر تحميل إحصائيات اللوحة/i);
  });
});
