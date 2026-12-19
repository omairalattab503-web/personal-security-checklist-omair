import defaults, { type Change } from '~/data/updates';
import { localize } from '~/data/localize';
import { useArabic } from '~/store/language';
import { useChecklist } from '~/store/local-checklist-store';
import { useComputed$, component$, useContextProvider, Slot } from '@builder.io/qwik';
import { routeLoader$, type RequestHandler } from '@builder.io/qwik-city';

import Navbar from '~/components/furniture/nav';
import Footer from '~/components/furniture/footer';
import { ChecklistContext } from '~/store/checklist-context';
import checklistData from '~/data/checklist';

export const usePublished = routeLoader$(({ platform, url }) => {
  const updates =
    (platform as { incomingMessage?: { published?: Change[] } } | undefined)?.incomingMessage?.published ?? defaults;
  const path = url.pathname.replace(/q-data\.json$/, '');
  return updates
    .filter((r) => r.kind !== 'article' || path === '/article/' || path === '/article/' + r.id + '/')
    .map((r) =>
      path === '/article/' && r.kind === 'article' && !r.hidden
        ? { ...r, ar: { ...r.ar, body: '' }, en: { ...r.en, body: '' } }
        : r,
    );
});
export const useChecklists = routeLoader$(() => checklistData);

export const onGet: RequestHandler = async ({ cacheControl }) => {
  cacheControl({ noCache: true });
};

export default component$(() => {
  const checklists = useChecklists();
  const ar = useArabic();
  const published = usePublished();
  const local = useChecklist();
  const sections = useComputed$(() =>
    localize(local.checklist.checklist ?? checklists.value, ar.value, published.value),
  );
  useContextProvider(ChecklistContext, sections);

  return (
    <>
      <Navbar />
      <main class="bg-base-100 min-h-full">
        <Slot />
      </main>
      <Footer />
    </>
  );
});
