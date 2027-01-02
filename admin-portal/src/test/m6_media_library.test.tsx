import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it } from 'vitest';
import { App } from '../App';
import {
  inspectMagicBytes,
  validateMediaFileBeforeUpload,
} from '../services/mediaUpload';
import { createMockBackend } from './mockBackend';

function makeFile(bytes: number[], name: string, type = 'application/octet-stream'): File {
  const arr = new Uint8Array(bytes);
  return new File([arr], name, { type });
}

describe('Phase 04 M6 — Magic-Byte Validator', () => {
  it('accepts genuine JPEG, PNG, WebP, AVIF, MP4, WebM and rejects SVG/HTML/disguised files', async () => {
    expect(inspectMagicBytes(new Uint8Array([0xff, 0xd8, 0xff, 0xe0]))).toBe('image/jpeg');
    expect(
      inspectMagicBytes(new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])),
    ).toBe('image/png');
    expect(
      inspectMagicBytes(
        new Uint8Array([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]),
      ),
    ).toBe('image/webp');
    expect(
      inspectMagicBytes(
        new Uint8Array([0, 0, 0, 0x1c, 0x66, 0x74, 0x79, 0x70, 0x61, 0x76, 0x69, 0x66]),
      ),
    ).toBe('image/avif');
    expect(
      inspectMagicBytes(
        new Uint8Array([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70, 0x6d, 0x70, 0x34, 0x32]),
      ),
    ).toBe('video/mp4');
    expect(inspectMagicBytes(new Uint8Array([0x1a, 0x45, 0xdf, 0xa3]))).toBe('video/webm');

    // Disguised SVG with .png filename MUST be rejected
    const svgAsPng = makeFile(
      Array.from(new TextEncoder().encode('<svg xmlns="http://www.w3.org/2000/svg"></svg>')),
      'evil.png',
      'image/png',
    );
    const svgRes = await validateMediaFileBeforeUpload(svgAsPng);
    expect(svgRes.valid).toBe(false);
    expect(svgRes.errorCode).toBe('UNSUPPORTED_FORMAT');

    // Oversized image rejected
    const bigJpg = makeFile([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10], 'huge.jpg', 'image/jpeg');
    const bigRes = await validateMediaFileBeforeUpload(bigJpg, { maxImageBytes: 3 });
    expect(bigRes.valid).toBe(false);
    expect(bigRes.errorCode).toBe('FILE_TOO_LARGE');
  });
});

describe('Phase 04 M6 — Media Library UI, Privacy, Upload Recovery, Bulk Delete & M5 Gallery', () => {
  beforeEach(() => {
    window.localStorage.clear();
    window.history.replaceState({}, '', '/media');
  });

  it('switches grid/list views, keeps private assets locked, and requests signed URL only on preview', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair Admin',
      },
    });
    render(<App backend={backend} />);

    // Grid displays public + private locked tile
    expect(await screen.findByText('hero-2fa-guide.webp')).toBeInTheDocument();
    expect(screen.getByText(/ملف خاص — معاينة موقّعة فقط/i)).toBeInTheDocument();

    // Open private asset detail drawer: Copy Public URL MUST NOT appear
    await user.click(screen.getAllByRole('button', { name: 'internal-architecture.png' })[0]);
    expect(await screen.findByText(/تفاصيل الملف/i)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /نسخ الرابط العام/i })).not.toBeInTheDocument();

    // Trigger Preview inside detail drawer -> invokes getPrivateMediaUrl
    const drawer = screen.getByRole('complementary', { name: /تفاصيل الملف/i });
    await user.click(within(drawer).getByRole('button', { name: /^معاينة$/i }));
    await waitFor(() => expect(backend.privateUrlSpy).toHaveBeenCalledWith('med-priv-3', 'hero1200'));

    // Close preview and switch to list view
    const closeBtns = screen.getAllByRole('button', { name: /إغلاق/i });
    await user.click(closeBtns[closeBtns.length - 1]);
    await user.click(screen.getByRole('button', { name: /عرض قائمة/i }));
    expect(screen.getByRole('table')).toBeInTheDocument();
  });

  it('completes signed upload workflow (validate -> ticket -> upload -> finalize) and supports retry on transient error', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair Admin',
      },
      failUploadOnce: true,
    });
    render(<App backend={backend} />);

    await screen.findByText('hero-2fa-guide.webp');
    await user.click(screen.getByRole('button', { name: /رفع وسائط/i }));

    const fileInput = screen.getByLabelText(/اختيار ملفات/i) as HTMLInputElement;
    const validPng = makeFile(
      [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 1],
      'banner-safe.png',
      'image/png',
    );
    await user.upload(fileInput, validPng);
    await user.click(screen.getByRole('button', { name: /بدء الرفع الآمن/i }));

    // First attempt fails transiently
    expect(await screen.findByText(/Simulated transient network error/i)).toBeInTheDocument();
    expect(backend.finalizeSpy).not.toHaveBeenCalled();

    // Retry succeeds and finalizes
    await user.click(screen.getByRole('button', { name: /^إعادة$/i }));
    await waitFor(() => expect(backend.finalizeSpy).toHaveBeenCalledTimes(1));
  });

  it('protects referencing assets in detail drawer, runs Admin bulk delete, and restricts Editor privileges', async () => {
    const user = userEvent.setup();
    const adminBackend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair Admin',
      },
    });
    const { unmount } = render(<App backend={adminBackend} />);

    // Referenced image shows post link & disabled delete button
    await screen.findByText('hero-2fa-guide.webp');
    await user.click(screen.getAllByRole('button', { name: 'hero-2fa-guide.webp' })[0]);
    expect(await screen.findByText(/الحذف محظور لأن الملف مرتبط/i)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /حذف الملف/i })).toBeDisabled();

    // Bulk select referenced + unreferenced asset
    await user.click(screen.getByLabelText('Select hero-2fa-guide.webp'));
    await user.click(screen.getByLabelText('Select phishing-awareness.mp4'));
    await user.click(screen.getByRole('button', { name: /حذف المحدد/i }));
    const confirmBtns = await screen.findAllByRole('button', { name: /حذف المحدد/i });
    await user.click(confirmBtns[confirmBtns.length - 1]);
    await waitFor(() => expect(adminBackend.bulkDeleteSpy).toHaveBeenCalledTimes(1));
    expect(await screen.findByText(/محمي \(مستخدم\): 1/i)).toBeInTheDocument();

    // Retry cleanup button works
    await user.click(screen.getAllByRole('button', { name: /إعادة التنظيف/i })[0]);
    await waitFor(() => expect(adminBackend.retryCleanupSpy).toHaveBeenCalledTimes(1));
    unmount();

    // Editor cannot see Cloudinary usage card, bulk checkboxes, or delete button
    const editorBackend = createMockBackend({
      initialUser: {
        uid: 'ed1',
        email: 'editor@cyberelle.org',
        emailVerified: true,
        displayName: 'Sara Editor',
      },
      profile: { uid: 'ed1', role: 'editor', displayName: 'Sara Editor' },
    });
    render(<App backend={editorBackend} />);
    await screen.findByText('hero-2fa-guide.webp');
    expect(screen.queryByText(/استهلاك خطة Cloudinary المجانية/i)).not.toBeInTheDocument();
    expect(screen.queryByLabelText('Select hero-2fa-guide.webp')).not.toBeInTheDocument();
  });

  it('integrates verified gallery image picker directly inside M5 PostEditorPage', async () => {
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

    const galleryBtn = await screen.findByRole('button', { name: /إضافة صور للمعرض/i });
    await user.click(galleryBtn);
    const pick = await screen.findByRole('button', { name: /hero-2fa-guide\.webp/i });
    await user.click(pick);
    expect(await screen.findByText('med-img-1')).toBeInTheDocument();
  });
});
