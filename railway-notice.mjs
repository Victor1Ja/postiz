// Served instead of Postiz when it can't start (railway-entrypoint.sh), so the deploy stays up
// with an explanation rather than restarting its processes forever. The health check path
// (/api/) answers 200 for Railway; every other path shows the notice.
import http from 'node:http';

const [title = 'Postiz is not running', body = ''] = process.argv.slice(2);
const esc = (s) => s.replace(/[<>&]/g, (c) => ({ '<': '&lt;', '>': '&gt;', '&': '&amp;' })[c]);
const page = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>${esc(title)}</title>
<body style="font:16px/1.5 system-ui,sans-serif;max-width:40em;margin:4em auto;padding:0 1em">
<h1>${esc(title)}</h1>
<p>${esc(body)}</p>
<p>The service's <b>Deploy Logs</b> on Railway say the same. Your data is untouched.</p>
</body>`;

http
  .createServer((req, res) => {
    const path = (req.url || '/').split('?')[0];
    if (path === '/api/' || path === '/api') {
      res.writeHead(200, { 'content-type': 'application/json' });
      return res.end('{"status":"notice"}');
    }
    res.writeHead(503, { 'content-type': 'text/html; charset=utf-8', 'retry-after': '60' });
    res.end(page);
  })
  .listen(Number(process.env.PORT) || 5000, '::');
