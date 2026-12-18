import { component$ } from '@builder.io/qwik';
export default component$((props: { icon: string; size?: number; class?: string }) => (
  <svg
    class={props.class}
    aria-hidden="true"
    width={props.size ?? 20}
    height={props.size ?? 20}
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="1.7"
    stroke-linecap="round"
    stroke-linejoin="round"
  >
    <use href={'/icons.svg#' + props.icon} />
  </svg>
));
