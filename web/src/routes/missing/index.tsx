import type { RequestHandler } from '@builder.io/qwik-city';
export { default, head } from '../_404';
export const onGet: RequestHandler = ({ status, platform }) => {
  if (!(platform as { incomingMessage?: unknown } | undefined)?.incomingMessage) return;
  status(404);
};
