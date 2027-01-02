import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it } from 'vitest';
import { App } from '../App';
import { createMockBackend } from './mockBackend';

const superAdminUser = {
  uid: 'uid-staff',
  email: 'omair@cyberelle.org',
  emailVerified: true,
  displayName: 'م. عمير العطاب',
};

function renderPortalAt(
  path: string,
  role: 'editor' | 'admin' | 'super_admin' = 'super_admin',
  locale: 'ar' | 'en' = 'en',
) {
  window.history.pushState({}, '', path);
  localStorage.setItem('cy_admin_locale', locale);
  const backend = createMockBackend({
    initialUser: superAdminUser,
    profile: { uid: 'uid-staff', role, displayName: 'م. عمير العطاب' },
  });
  render(<App backend={backend} />);
  return backend;
}

describe('Phase 04 M8 — Governance Admin Portal (Notifications, RBAC, Logs & Settings)', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  it('renders Notification Center, enforces composer validation, previews live, dispatches & retries partial failure', async () => {
    const user = userEvent.setup();
    renderPortalAt('/notifications', 'admin', 'en');

    expect(await screen.findByText('Notification Center')).toBeInTheDocument();
    expect(await screen.findByText('Security Alert: WhatsApp Phishing Links')).toBeInTheDocument();
    expect(screen.getAllByText('Partial Failure').length).toBeGreaterThanOrEqual(1);

    // Retry partial failure
    await user.click(screen.getByRole('button', { name: /Retry Failed/i }));
    await waitFor(() => {
      expect(screen.getAllByText(/Retry finished/i).length).toBeGreaterThanOrEqual(1);
    });

    // Open composer, save validation error on empty submit, then compose & dispatch
    await user.click(screen.getByRole('button', { name: /New Notification/i }));
    expect(await screen.findByText('Compose Notification')).toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: /Review & Send/i }));
    expect(await screen.findByText(/Please provide both Arabic and English/i)).toBeInTheDocument();

    await user.type(screen.getByLabelText('Arabic Title'), 'تنبيه جديد');
    await user.type(screen.getByLabelText('Arabic Message'), 'تحققي من إعدادات الخصوصية.');
    await user.type(screen.getByLabelText('English Title'), 'New Privacy Tip');
    await user.type(screen.getByLabelText('English Message'), 'Review your privacy settings today.');

    await user.click(screen.getByRole('button', { name: /Review & Send/i }));
    expect(await screen.findByText('Confirm Notification Dispatch?')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Send Now' }));

    await waitFor(() => {
      expect(screen.getAllByText('New Privacy Tip').length).toBeGreaterThanOrEqual(1);
    });
  }, 15000);

  it('blocks editors from governance routes with 403 insufficient permissions', async () => {
    renderPortalAt('/notifications', 'editor', 'en');
    expect(await screen.findByText('Insufficient Permissions (403)')).toBeInTheDocument();

    window.history.pushState({}, '', '/settings');
    renderPortalAt('/settings', 'admin', 'en');
    expect(await screen.findAllByText('Insufficient Permissions (403)')).toBeTruthy();
  });

  it('manages staff roles with self-revocation protection for super_admin', async () => {
    const user = userEvent.setup();
    renderPortalAt('/users-roles', 'super_admin', 'en');

    expect((await screen.findAllByText('Users & Permissions')).length).toBeGreaterThanOrEqual(1);
    expect(await screen.findByText('Noura Editorial Admin')).toBeInTheDocument();
    expect(screen.getByText('You (protected)')).toBeInTheDocument();

    // Assign new staff role
    await user.click(screen.getByRole('button', { name: /Assign Staff Role/i }));
    await user.type(screen.getByLabelText('Target Firebase User UID'), 'uid-new-editor');
    await user.type(screen.getByLabelText('Display Name'), 'Lama Contributor');
    await user.click(screen.getByRole('button', { name: 'Save Role' }));

    await waitFor(() => {
      expect(screen.getByText('Lama Contributor')).toBeInTheDocument();
    });
  });

  it('filters audit logs and expands redacted entry details', async () => {
    const user = userEvent.setup();
    renderPortalAt('/activity-logs', 'admin', 'en');

    expect(await screen.findByText('Audit Log Center')).toBeInTheDocument();
    expect(await screen.findByText('notifications.dispatch')).toBeInTheDocument();

    await user.selectOptions(screen.getByLabelText('All categories'), 'roles');
    await waitFor(() => {
      expect(screen.getByText('role.revoke')).toBeInTheDocument();
      expect(screen.queryByText('notifications.dispatch')).not.toBeInTheDocument();
    });

    await user.click(screen.getByRole('button', { name: 'Inspect' }));
    expect(await screen.findByText(/Changed keys/i)).toBeInTheDocument();
  });

  it('prompts confirmation before toggling off an operational kill-switch in Settings', async () => {
    const user = userEvent.setup();
    renderPortalAt('/settings', 'super_admin', 'en');

    expect(await screen.findByText('Publishing & Scheduling Controls')).toBeInTheDocument();
    const notifSwitch = await screen.findByRole('switch', {
      name: /Enable Push Notification Dispatch/i,
    });
    expect(notifSwitch).toBeChecked();

    await user.click(notifSwitch);
    expect(notifSwitch).not.toBeChecked();

    await user.click(screen.getByRole('button', { name: 'Save Settings' }));
    expect(
      await screen.findByText('Confirm Operational Kill-Switch Change?'),
    ).toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: 'Confirm' }));
    await waitFor(() => {
      expect(screen.getAllByText(/Platform settings updated/i).length).toBeGreaterThanOrEqual(1);
    });
  });

  it('renders Arabic RTL governance workspace cleanly', async () => {
    renderPortalAt('/notifications', 'super_admin', 'ar');
    expect(await screen.findByText('مركز الإشعارات')).toBeInTheDocument();
    expect(document.documentElement.dir).toBe('rtl');
  });
});
