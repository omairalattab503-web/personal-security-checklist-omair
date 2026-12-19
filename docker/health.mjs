import http from 'node:http';

const host = new URL(process.env.SITE_ORIGIN).host;
const req = http.get({
  hostname: '127.0.0.1',
  port: process.env.PORT || 8080,
  path: '/healthz',
  headers: { Host: host },
}, (res) => {
  let body = '';
  res.on('data', (chunk) => (body += chunk));
  res.on('end', () => {
    if (res.statusCode !== 200 || body !== 'ok') process.exitCode = 1;
  });
});
req.setTimeout(3000, () => req.destroy(new Error('Health check timed out')));
