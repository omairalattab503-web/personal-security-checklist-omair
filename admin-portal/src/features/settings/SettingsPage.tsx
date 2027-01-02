import { Bell, Image as ImageIcon, Lock, Save, Server, Settings } from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import { ErrorBanner, SkeletonCard, StatusBadge } from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type {
  NotificationType,
  PlatformSettingsResponse,
} from '../../services/portalBackend';

const ALL_NOTIF_CATS: readonly NotificationType[] = [
  'new_post',
  'security_alert',
  'featured_content',
  'educational_update',
  'announcement',
];

export function SettingsPage() {
  const { backend } = useAuth();
  const { strings } = useI18n();
  const { pushToast } = useToast();
  const sStrings = strings.governance.settings;
  const nTypes = strings.governance.notifications.types;

  const [env, setEnv] = useState<PlatformSettingsResponse['environment'] | null>(null);
  const [originalSwitches, setOriginalSwitches] = useState({
    publishingEnabled: true,
    schedulingEnabled: true,
    notificationsEnabled: true,
  });

  const [publishingEnabled, setPublishingEnabled] = useState(true);
  const [schedulingEnabled, setSchedulingEnabled] = useState(true);
  const [featuredPostLimit, setFeaturedPostLimit] = useState(5);
  const [maintenanceBannerAr, setMaintenanceBannerAr] = useState('');
  const [maintenanceBannerEn, setMaintenanceBannerEn] = useState('');

  const [notificationsEnabled, setNotificationsEnabled] = useState(true);
  const [enabledCats, setEnabledCats] = useState<NotificationType[]>([...ALL_NOTIF_CATS]);
  const [maxPerHour, setMaxPerHour] = useState(5);

  const [maxImageMb, setMaxImageMb] = useState(8);
  const [maxImageMp, setMaxImageMp] = useState(25);
  const [maxVideoMb, setMaxVideoMb] = useState(50);
  const [maxVideoSec, setMaxVideoSec] = useState(180);
  const [warnPercent, setWarnPercent] = useState(70);

  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirmOpen, setConfirmOpen] = useState(false);

  const loadSettings = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await backend.getPlatformSettings();
      setEnv(res.environment);
      setPublishingEnabled(res.publicSettings.publishingEnabled);
      setSchedulingEnabled(res.publicSettings.schedulingEnabled);
      setFeaturedPostLimit(res.publicSettings.featuredPostLimit);
      setMaintenanceBannerAr(res.publicSettings.maintenanceBannerAr ?? '');
      setMaintenanceBannerEn(res.publicSettings.maintenanceBannerEn ?? '');
      setNotificationsEnabled(res.adminSettings.notificationsEnabled);
      setEnabledCats(res.adminSettings.enabledNotificationCategories);
      setMaxPerHour(res.adminSettings.maxNotificationsPerHour);
      setMaxImageMb(Math.round(res.adminSettings.maxImageBytes / (1024 * 1024)));
      setMaxImageMp(res.adminSettings.maxImageMegapixels);
      setMaxVideoMb(Math.round(res.adminSettings.maxVideoBytes / (1024 * 1024)));
      setMaxVideoSec(res.adminSettings.maxVideoDurationSec);
      setWarnPercent(res.adminSettings.cloudinaryWarnPercent);
      setOriginalSwitches({
        publishingEnabled: res.publicSettings.publishingEnabled,
        schedulingEnabled: res.publicSettings.schedulingEnabled,
        notificationsEnabled: res.adminSettings.notificationsEnabled,
      });
    } catch {
      setError(sStrings.loadError);
    } finally {
      setLoading(false);
    }
  }, [backend, sStrings.loadError]);

  useEffect(() => {
    void loadSettings();
  }, [loadSettings]);

  const canEdit = env?.canEdit === true;

  function toggleCategory(cat: NotificationType) {
    setEnabledCats((prev) =>
      prev.includes(cat) ? prev.filter((c) => c !== cat) : [...prev, cat],
    );
  }

  async function commitSave() {
    setConfirmOpen(false);
    setSaving(true);
    setError(null);
    try {
      await backend.updatePlatformSettings({
        publishingEnabled,
        schedulingEnabled,
        featuredPostLimit: Math.max(1, Math.min(20, Math.round(featuredPostLimit))),
        maintenanceBannerAr: maintenanceBannerAr.trim() || null,
        maintenanceBannerEn: maintenanceBannerEn.trim() || null,
        notificationsEnabled,
        enabledNotificationCategories: enabledCats,
        maxNotificationsPerHour: Math.max(1, Math.min(20, Math.round(maxPerHour))),
        maxImageBytes: Math.max(1, Math.min(10, Math.round(maxImageMb))) * 1024 * 1024,
        maxImageMegapixels: Math.max(1, Math.min(25, Math.round(maxImageMp))),
        maxVideoBytes: Math.max(1, Math.min(100, Math.round(maxVideoMb))) * 1024 * 1024,
        maxVideoDurationSec: Math.max(5, Math.min(300, Math.round(maxVideoSec))),
        cloudinaryWarnPercent: Math.max(20, Math.min(95, Math.round(warnPercent))),
      });
      setOriginalSwitches({
        publishingEnabled,
        schedulingEnabled,
        notificationsEnabled,
      });
      pushToast(sStrings.savedToast, 'ok');
    } catch (err) {
      setError(err instanceof Error ? err.message : sStrings.loadError);
    } finally {
      setSaving(false);
    }
  }

  function handleSaveClick() {
    const killedSwitch =
      (originalSwitches.publishingEnabled && !publishingEnabled) ||
      (originalSwitches.schedulingEnabled && !schedulingEnabled) ||
      (originalSwitches.notificationsEnabled && !notificationsEnabled);
    if (killedSwitch) {
      setConfirmOpen(true);
    } else {
      void commitSave();
    }
  }

  if (loading) {
    return (
      <div className="cy-settings-grid">
        <SkeletonCard height={240} />
        <SkeletonCard height={240} />
        <SkeletonCard height={240} />
      </div>
    );
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
      {!canEdit && (
        <div className="cy-settings-banner">
          <Lock size={16} aria-hidden="true" style={{ color: 'var(--cy-info)' }} />
          <span>{sStrings.readOnlyNotice}</span>
        </div>
      )}

      {error && (
        <ErrorBanner
          message={error}
          retryLabel={strings.retry}
          onRetry={() => void loadSettings()}
        />
      )}

      {env && (
        <section className="cy-card">
          <div className="cy-card-header">
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
              <Server size={18} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
              <h2 className="cy-card-title">{sStrings.envTitle}</h2>
            </div>
            <StatusBadge tone="info">{env.appCheckMode}</StatusBadge>
          </div>
          <dl
            style={{
              margin: 0,
              display: 'grid',
              gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))',
              gap: '0.75rem 1rem',
              fontSize: '0.84rem',
            }}
          >
            <div>
              <dt style={{ color: 'var(--cy-sub)', fontSize: '0.75rem' }}>{sStrings.envProject}</dt>
              <dd className="cy-mono" style={{ margin: 0, fontWeight: 700 }} dir="ltr">{env.projectId}</dd>
            </div>
            <div>
              <dt style={{ color: 'var(--cy-sub)', fontSize: '0.75rem' }}>{sStrings.envRegion}</dt>
              <dd className="cy-mono" style={{ margin: 0, fontWeight: 700 }} dir="ltr">{env.region}</dd>
            </div>
            <div>
              <dt style={{ color: 'var(--cy-sub)', fontSize: '0.75rem' }}>{sStrings.envPlan}</dt>
              <dd style={{ margin: 0, fontWeight: 700 }}>{env.plan}</dd>
            </div>
            <div>
              <dt style={{ color: 'var(--cy-sub)', fontSize: '0.75rem' }}>{sStrings.envCloud}</dt>
              <dd className="cy-mono" style={{ margin: 0, fontWeight: 700 }} dir="ltr">{env.cloudinaryCloudName}</dd>
            </div>
            <div>
              <dt style={{ color: 'var(--cy-sub)', fontSize: '0.75rem' }}>{sStrings.envPreset}</dt>
              <dd className="cy-mono" style={{ margin: 0, fontWeight: 700 }} dir="ltr">{env.cloudinaryUploadPreset}</dd>
            </div>
          </dl>
        </section>
      )}

      <div className="cy-settings-grid">
        <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <Settings size={18} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
            <h2 className="cy-card-title">{sStrings.publishingCardTitle}</h2>
          </div>

          <label className="cy-switch-row" htmlFor="sw-publishing">
            <div>
              <div style={{ fontWeight: 700, fontSize: '0.88rem' }}>{sStrings.publishingEnabled}</div>
              <div style={{ fontSize: '0.77rem', color: 'var(--cy-sub)' }}>{sStrings.publishingEnabledDesc}</div>
            </div>
            <input
              id="sw-publishing"
              type="checkbox"
              role="switch"
              className="cy-switch"
              disabled={!canEdit}
              checked={publishingEnabled}
              onChange={(e) => setPublishingEnabled(e.target.checked)}
            />
          </label>

          <label className="cy-switch-row" htmlFor="sw-scheduling">
            <div>
              <div style={{ fontWeight: 700, fontSize: '0.88rem' }}>{sStrings.schedulingEnabled}</div>
              <div style={{ fontSize: '0.77rem', color: 'var(--cy-sub)' }}>{sStrings.schedulingEnabledDesc}</div>
            </div>
            <input
              id="sw-scheduling"
              type="checkbox"
              role="switch"
              className="cy-switch"
              disabled={!canEdit}
              checked={schedulingEnabled}
              onChange={(e) => setSchedulingEnabled(e.target.checked)}
            />
          </label>

          <div className="cy-field">
            <label htmlFor="featured-limit" className="cy-label">
              {sStrings.featuredLimitLabel}
            </label>
            <input
              id="featured-limit"
              type="number"
              min={1}
              max={20}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={featuredPostLimit}
              onChange={(e) => setFeaturedPostLimit(Number(e.target.value))}
            />
          </div>

          <div className="cy-field" dir="rtl">
            <label htmlFor="banner-ar" className="cy-label">
              {sStrings.bannerArLabel}
            </label>
            <input
              id="banner-ar"
              className="cy-input"
              maxLength={240}
              disabled={!canEdit}
              value={maintenanceBannerAr}
              onChange={(e) => setMaintenanceBannerAr(e.target.value)}
            />
          </div>

          <div className="cy-field" dir="ltr">
            <label htmlFor="banner-en" className="cy-label">
              {sStrings.bannerEnLabel}
            </label>
            <input
              id="banner-en"
              className="cy-input"
              maxLength={240}
              disabled={!canEdit}
              value={maintenanceBannerEn}
              onChange={(e) => setMaintenanceBannerEn(e.target.value)}
            />
          </div>
        </section>

        <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <Bell size={18} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
            <h2 className="cy-card-title">{sStrings.notificationsCardTitle}</h2>
          </div>

          <label className="cy-switch-row" htmlFor="sw-notifications">
            <div>
              <div style={{ fontWeight: 700, fontSize: '0.88rem' }}>{sStrings.notificationsEnabled}</div>
              <div style={{ fontSize: '0.77rem', color: 'var(--cy-sub)' }}>{sStrings.notificationsEnabledDesc}</div>
            </div>
            <input
              id="sw-notifications"
              type="checkbox"
              role="switch"
              className="cy-switch"
              disabled={!canEdit}
              checked={notificationsEnabled}
              onChange={(e) => setNotificationsEnabled(e.target.checked)}
            />
          </label>

          <div className="cy-field">
            <label htmlFor="max-per-hour" className="cy-label">
              {sStrings.maxPerHourLabel}
            </label>
            <input
              id="max-per-hour"
              type="number"
              min={1}
              max={20}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={maxPerHour}
              onChange={(e) => setMaxPerHour(Number(e.target.value))}
            />
          </div>

          <fieldset style={{ border: 0, margin: 0, padding: 0 }}>
            <legend className="cy-label" style={{ marginBlockEnd: '0.5rem' }}>
              {sStrings.enabledCategoriesLabel}
            </legend>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.45rem' }}>
              {ALL_NOTIF_CATS.map((cat) => (
                <label key={cat} className="cy-chip-check">
                  <input
                    type="checkbox"
                    disabled={!canEdit}
                    checked={enabledCats.includes(cat)}
                    onChange={() => toggleCategory(cat)}
                  />
                  <span>{nTypes[cat]}</span>
                </label>
              ))}
            </div>
          </fieldset>
        </section>

        <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
            <ImageIcon size={18} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
            <h2 className="cy-card-title">{sStrings.mediaCardTitle}</h2>
          </div>

          <div className="cy-field">
            <label htmlFor="max-img-mb" className="cy-label">
              {sStrings.maxImageMbLabel}
            </label>
            <input
              id="max-img-mb"
              type="number"
              min={1}
              max={10}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={maxImageMb}
              onChange={(e) => setMaxImageMb(Number(e.target.value))}
            />
          </div>

          <div className="cy-field">
            <label htmlFor="max-img-mp" className="cy-label">
              {sStrings.maxImageMpLabel}
            </label>
            <input
              id="max-img-mp"
              type="number"
              min={1}
              max={25}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={maxImageMp}
              onChange={(e) => setMaxImageMp(Number(e.target.value))}
            />
          </div>

          <div className="cy-field">
            <label htmlFor="max-vid-mb" className="cy-label">
              {sStrings.maxVideoMbLabel}
            </label>
            <input
              id="max-vid-mb"
              type="number"
              min={1}
              max={100}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={maxVideoMb}
              onChange={(e) => setMaxVideoMb(Number(e.target.value))}
            />
          </div>

          <div className="cy-field">
            <label htmlFor="max-vid-sec" className="cy-label">
              {sStrings.maxVideoSecLabel}
            </label>
            <input
              id="max-vid-sec"
              type="number"
              min={5}
              max={300}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={maxVideoSec}
              onChange={(e) => setMaxVideoSec(Number(e.target.value))}
            />
          </div>

          <div className="cy-field">
            <label htmlFor="warn-percent" className="cy-label">
              {sStrings.warnPercentLabel}
            </label>
            <input
              id="warn-percent"
              type="number"
              min={20}
              max={95}
              className="cy-input cy-mono"
              disabled={!canEdit}
              value={warnPercent}
              onChange={(e) => setWarnPercent(Number(e.target.value))}
            />
          </div>
        </section>
      </div>

      {canEdit && (
        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            disabled={saving}
            onClick={handleSaveClick}
          >
            <Save size={16} aria-hidden="true" />
            <span>{saving ? sStrings.savingBtn : sStrings.saveBtn}</span>
          </button>
        </div>
      )}

      <ConfirmDialog
        open={confirmOpen}
        destructive
        title={sStrings.killSwitchConfirmTitle}
        description={sStrings.killSwitchConfirmDesc}
        confirmLabel={strings.confirm}
        cancelLabel={strings.cancel}
        onCancel={() => setConfirmOpen(false)}
        onConfirm={() => void commitSave()}
      />
    </div>
  );
}
