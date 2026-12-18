import { readFileSync } from 'node:fs';
import { defineConfig, type UserConfig } from 'vite';
import { qwikVite } from '@builder.io/qwik/optimizer';
import { qwikCity } from '@builder.io/qwik-city/vite';
import tsconfigPaths from 'vite-tsconfig-paths';
import { viteStaticCopy } from 'vite-plugin-static-copy';

export default defineConfig((): UserConfig => {
  return {
    plugins: [
      {
        name: 'published-content',
        enforce: 'pre',
        load(id) {
          if (process.env.NEXARYX_UPDATES && id.endsWith('/src/data/updates.json'))
            return readFileSync(process.env.NEXARYX_UPDATES, 'utf8');
        },
      },
      qwikCity(),
      qwikVite(),
      tsconfigPaths(),
      viteStaticCopy({
        targets: [
          {
            src: '../personal-security-checklist.yml',
            dest: 'public',
          },
        ],
      }),
    ],
    optimizeDeps: {
      include: ['chart.js', 'js-yaml', 'marked', 'progressbar.js', 'tailwindcss/colors'],
    },
    server: {
      fs: {
        allow: ['.', '../personal-security-checklist.yml'],
      },
      headers: {
        'Cache-Control': 'public, max-age=0',
      },
    },
    preview: {
      headers: {
        'Cache-Control': 'public, max-age=600',
      },
    },
  };
});
