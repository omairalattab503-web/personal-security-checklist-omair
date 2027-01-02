import {
  Activity,
  Bell,
  FileText,
  FolderKanban,
  Image as ImageIcon,
  LayoutDashboard,
  Settings,
  ShieldCheck,
  Tag,
  type LucideIcon,
} from 'lucide-react';
import type { PortalStrings } from '../i18n/en';
import type { AdminRole } from '../services/portalBackend';

export type NavGroupKey = 'overview' | 'content' | 'governance';

export interface NavItemConfig {
  id: keyof PortalStrings['nav'];
  path: string;
  group: NavGroupKey;
  icon: LucideIcon;
  allowedRoles: readonly AdminRole[];
  milestoneBadge?: string;
}

const ALL_STAFF: readonly AdminRole[] = ['editor', 'admin', 'super_admin'];
const ADMIN_PLUS: readonly AdminRole[] = ['admin', 'super_admin'];
const SUPER_ONLY: readonly AdminRole[] = ['super_admin'];

/**
 * 9 approved Admin Portal sections aligned 1:1 with PHASE_04_SECURITY_DESIGN.md RBAC matrix.
 */
export const NAV_ITEMS: readonly NavItemConfig[] = [
  {
    id: 'dashboard',
    path: '/',
    group: 'overview',
    icon: LayoutDashboard,
    allowedRoles: ALL_STAFF,
  },
  {
    id: 'posts',
    path: '/posts',
    group: 'content',
    icon: FileText,
    allowedRoles: ALL_STAFF,
    milestoneBadge: 'M5',
  },
  {
    id: 'categories',
    path: '/categories',
    group: 'content',
    icon: FolderKanban,
    allowedRoles: ALL_STAFF,
    milestoneBadge: 'M5',
  },
  {
    id: 'tags',
    path: '/tags',
    group: 'content',
    icon: Tag,
    allowedRoles: ALL_STAFF,
    milestoneBadge: 'M5',
  },
  {
    id: 'media',
    path: '/media',
    group: 'content',
    icon: ImageIcon,
    allowedRoles: ALL_STAFF,
    milestoneBadge: 'M6',
  },
  {
    id: 'notifications',
    path: '/notifications',
    group: 'governance',
    icon: Bell,
    allowedRoles: ADMIN_PLUS,
    milestoneBadge: 'M8',
  },
  {
    id: 'usersRoles',
    path: '/users-roles',
    group: 'governance',
    icon: ShieldCheck,
    allowedRoles: SUPER_ONLY,
    milestoneBadge: 'M8',
  },
  {
    id: 'activityLogs',
    path: '/activity-logs',
    group: 'governance',
    icon: Activity,
    allowedRoles: ADMIN_PLUS,
    milestoneBadge: 'M8',
  },
  {
    id: 'settings',
    path: '/settings',
    group: 'governance',
    icon: Settings,
    allowedRoles: SUPER_ONLY,
    milestoneBadge: 'M8',
  },
];
