import { build } from 'vite';
import { resolve } from 'node:path';
import { writeFileSync } from 'node:fs';

const [visual] = await build({
  configFile: false,
  logLevel: 'error',
  publicDir: false,
  build: { write: false, lib: { entry: resolve('admin/visual.js'), formats: ['es'], fileName: 'visual' } },
});
export default visual.output[0].code;
if (process.argv.includes('--write')) writeFileSync('dist/admin/visual.js', visual.output[0].code);
