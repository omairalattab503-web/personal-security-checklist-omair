import { component$ } from '@builder.io/qwik';
import Hero from '~/components/furniture/hero';
import SectionLinkGrid from '~/components/psc/section-link-grid';
import Progress from '~/components/psc/progress';
export default component$(() => (
  <>
    <Hero />
    <Progress />
    <SectionLinkGrid />
  </>
));
