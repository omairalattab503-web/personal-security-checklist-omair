import changes from './updates.json';
import type { Priority } from '~/types/PSC';

type Copy = { title: string; description: string; body: string; warning?: string };
export type Change = {
  kind: 'article' | 'item' | 'section';
  id: string;
  section: string;
  ar: Copy;
  en: Copy;
  priority: Priority;
  hidden: boolean;
  summary: boolean;
};
export default changes as unknown as Change[];
