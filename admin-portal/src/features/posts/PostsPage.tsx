import {
  AlertTriangle,
  Bell,
  BookOpen,
  FileEdit,
  FileText,
  Plus,
  Search,
  Sparkles,
} from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonTable,
  StatusBadge,
} from '../../design-system/States';
import { useAuth } from '../../app/AuthContext';
import { useI18n } from '../../i18n/I18nContext';
import type {
  CategoryItem,
  PostContentType,
  PostListItem,
  PostStatus,
  TagItem,
} from '../../services/portalBackend';

function statusTone(
  status: PostStatus,
): 'ok' | 'warn' | 'danger' | 'info' | 'brand' | 'muted' {
  switch (status) {
    case 'published':
      return 'ok';
    case 'scheduled':
      return 'warn';
    case 'in_review':
      return 'info';
    case 'draft':
      return 'brand';
    default:
      return 'muted';
  }
}

function contentTypeIcon(type: PostContentType) {
  if (type === 'security_alert') return AlertTriangle;
  if (type === 'story') return BookOpen;
  return FileText;
}

function formatDate(iso: string | null, locale: 'ar' | 'en'): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(d);
}

export function PostsPage() {
  const { backend, hasRole } = useAuth();
  const { strings, locale } = useI18n();
  const navigate = useNavigate();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [posts, setPosts] = useState<PostListItem[]>([]);
  const [categories, setCategories] = useState<CategoryItem[]>([]);
  const [tags, setTags] = useState<TagItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<PostStatus | ''>('');
  const [typeFilter, setTypeFilter] = useState<PostContentType | ''>('');
  const [categoryFilter, setCategoryFilter] = useState('');
  const [tagFilter, setTagFilter] = useState('');

  const loadTaxonomy = useCallback(async () => {
    try {
      const [cats, tgs] = await Promise.all([
        backend.listCategories(),
        backend.listTags(),
      ]);
      setCategories(cats);
      setTags(tgs);
    } catch {
      // Non-fatal; filters remain usable
    }
  }, [backend]);

  const loadPosts = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await backend.listPosts({
        limit: 50,
        ...(statusFilter ? { status: statusFilter } : {}),
        ...(typeFilter ? { contentType: typeFilter } : {}),
        ...(categoryFilter ? { categoryId: categoryFilter } : {}),
        ...(tagFilter ? { tagId: tagFilter } : {}),
        ...(search.trim() ? { search: search.trim() } : {}),
      });
      setPosts(res);
    } catch {
      setError(strings.cms.loadPostsError);
    } finally {
      setLoading(false);
    }
  }, [backend, statusFilter, typeFilter, categoryFilter, tagFilter, search, strings.cms.loadPostsError]);

  useEffect(() => {
    void loadTaxonomy();
  }, [loadTaxonomy]);

  useEffect(() => {
    const t = window.setTimeout(() => void loadPosts(), 180);
    return () => window.clearTimeout(t);
  }, [loadPosts]);

  const categoryMap = new Map(categories.map((c) => [c.id, c]));

  const columns: TableColumn<PostListItem>[] = [
    {
      key: 'title',
      header: strings.cms.postCols.title,
      isRowHeader: true,
      render: (p) => {
        const displayTitle =
          locale === 'ar' ? p.titleAr || p.titleEn : p.titleEn || p.titleAr;
        return (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.2rem', minInlineSize: '150px', maxInlineSize: '290px' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', flexWrap: 'wrap' }}>
              <Link
                to={`/posts/${p.id}`}
                style={{ fontWeight: 700, color: 'var(--cy-text)', textDecoration: 'none' }}
              >
                {displayTitle}
              </Link>
              {p.featured && (
                <StatusBadge tone="brand">
                  <Sparkles size={11} aria-hidden="true" />
                  <span>{strings.cms.featured}</span>
                </StatusBadge>
              )}
            </div>
            <span className="cy-mono" style={{ fontSize: '0.73rem', color: 'var(--cy-sub)', display: 'inline-flex', alignItems: 'center', gap: '0.35rem', flexWrap: 'wrap' }}>
              <bdi dir="ltr">{p.slug}</bdi>
              <span>·</span>
              <bdi>{strings.cms.readingTime(p.readingTimeMin)}</bdi>
            </span>
          </div>
        );
      },
    },
    {
      key: 'type',
      header: strings.cms.postCols.type,
      render: (p) => {
        const Icon = contentTypeIcon(p.contentType);
        const tone =
          p.contentType === 'security_alert'
            ? p.alertSeverity === 'critical'
              ? 'danger'
              : 'warn'
            : p.contentType === 'story'
              ? 'info'
              : 'muted';
        return (
          <StatusBadge tone={tone}>
            <Icon size={12} aria-hidden="true" />
            <span>{strings.cms.contentTypes[p.contentType]}</span>
          </StatusBadge>
        );
      },
    },
    {
      key: 'status',
      header: strings.cms.postCols.status,
      render: (p) => (
        <StatusBadge tone={statusTone(p.status)}>
          {strings.cms.statuses[p.status]}
        </StatusBadge>
      ),
    },
    {
      key: 'category',
      header: strings.cms.postCols.category,
      render: (p) => {
        const cat = categoryMap.get(p.categoryId);
        return (
          <span style={{ fontSize: '0.84rem', color: 'var(--cy-sub)' }}>
            {cat ? (locale === 'ar' ? cat.nameAr : cat.nameEn) : p.categoryId}
          </span>
        );
      },
    },
    {
      key: 'version',
      header: strings.cms.postCols.version,
      render: (p) => (
        <span className="cy-mono" style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
          {strings.cms.versionBadge(p.currentVersion)}
        </span>
      ),
    },
    {
      key: 'updated',
      header: strings.cms.postCols.updated,
      render: (p) => (
        <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', whiteSpace: 'nowrap' }}>
          {formatDate(p.updatedAt, locale)}
        </span>
      ),
    },
    {
      key: 'actions',
      header: strings.cms.postCols.actions,
      render: (p) => (
        <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem', whiteSpace: 'nowrap' }}
            onClick={() => navigate(`/posts/${p.id}`)}
          >
            <FileEdit size={13} aria-hidden="true" />
            <span>{strings.cms.edit}</span>
          </button>
          {isAdmin && p.status === 'published' && p.visibility === 'public' && (
            <button
              type="button"
              className="cy-icon-btn"
              style={{ inlineSize: '32px', blockSize: '32px' }}
              title={strings.governance.notifications.sendForPost}
              aria-label={strings.governance.notifications.sendForPost}
              onClick={() => navigate(`/notifications?postId=${encodeURIComponent(p.id)}`)}
            >
              <Bell size={14} aria-hidden="true" />
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <>
      <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        <div className="cy-toolbar">
          <div className="cy-filters-row">
            <div className="cy-input-wrap" style={{ flex: '1 1 170px', maxInlineSize: '230px' }}>
              <input
                type="search"
                className="cy-input"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={strings.cms.searchPosts}
                aria-label={strings.cms.searchPosts}
                style={{ paddingInlineStart: '2.35rem' }}
              />
              <Search
                size={16}
                aria-hidden="true"
                style={{
                  position: 'absolute',
                  insetInlineStart: '0.8rem',
                  color: 'var(--cy-sub)',
                  pointerEvents: 'none',
                }}
              />
            </div>

            <select
              className="cy-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value as PostStatus | '')}
              aria-label={strings.cms.filterStatus}
            >
              <option value="">
                {strings.cms.filterStatus}: {strings.cms.filterAll}
              </option>
              {(['draft', 'in_review', 'scheduled', 'published', 'archived'] as const).map(
                (st) => (
                  <option key={st} value={st}>
                    {strings.cms.statuses[st]}
                  </option>
                ),
              )}
            </select>

            <select
              className="cy-select"
              value={typeFilter}
              onChange={(e) => setTypeFilter(e.target.value as PostContentType | '')}
              aria-label={strings.cms.filterType}
            >
              <option value="">
                {strings.cms.filterType}: {strings.cms.filterAll}
              </option>
              {(['article', 'story', 'security_alert'] as const).map((t) => (
                <option key={t} value={t}>
                  {strings.cms.contentTypes[t]}
                </option>
              ))}
            </select>

            <select
              className="cy-select"
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
              aria-label={strings.cms.filterCategory}
            >
              <option value="">
                {strings.cms.filterCategory}: {strings.cms.filterAll}
              </option>
              {categories.map((c) => (
                <option key={c.id} value={c.id}>
                  {locale === 'ar' ? c.nameAr : c.nameEn}
                </option>
              ))}
            </select>

            {tags.length > 0 && (
              <select
                className="cy-select"
                value={tagFilter}
                onChange={(e) => setTagFilter(e.target.value)}
                aria-label={strings.cms.filterTag}
              >
                <option value="">
                  {strings.cms.filterTag}: {strings.cms.filterAll}
                </option>
                {tags.map((t) => (
                  <option key={t.id} value={t.id}>
                    {locale === 'ar' ? t.nameAr : t.nameEn}
                  </option>
                ))}
              </select>
            )}
          </div>

          <button
            type="button"
            className="cy-btn cy-btn-primary"
            onClick={() => navigate('/posts/new')}
          >
            <Plus size={16} aria-hidden="true" />
            <span>{strings.cms.newPost}</span>
          </button>
        </div>

        {error && (
          <ErrorBanner
            message={error}
            retryLabel={strings.retry}
            onRetry={() => void loadPosts()}
          />
        )}

        {loading ? (
          <SkeletonTable rows={5} />
        ) : posts.length === 0 ? (
          <EmptyState
            icon={FileText}
            title={strings.cms.noPostsTitle}
            description={strings.cms.noPostsDesc}
            action={
              <button
                type="button"
                className="cy-btn cy-btn-primary"
                onClick={() => navigate('/posts/new')}
              >
                <Plus size={16} aria-hidden="true" />
                <span>{strings.cms.newPost}</span>
              </button>
            }
          />
        ) : (
          <DataTable
            caption={strings.nav.posts}
            columns={columns}
            rows={posts}
            rowKey={(p) => p.id}
          />
        )}
      </section>
    </>
  );
}
