import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ASSETS_DIR = path.resolve(__dirname, 'assets');
const PORT = Number(process.env.PORT) || 3000;
const HOST = '0.0.0.0';

const MIME_TYPES = {
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp',
};

const HTML = `<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>NIGHTWIRE — Game Icon Preview</title>
    <meta name="description" content="A cinematic interactive story by WAE STUDIO" />
    <link rel="icon" type="image/png" href="/assets/icon.png" />
    <style>
      * { box-sizing: border-box; }
      body {
        margin: 0;
        min-height: 100vh;
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 24px;
        background: radial-gradient(circle at top, #17223a 0%, #0b0f1a 55%, #05070d 100%);
        color: #f2f4f8;
        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      }
      .card {
        width: 100%;
        max-width: 440px;
        background: rgba(20, 26, 42, 0.92);
        border: 1px solid rgba(255, 255, 255, 0.08);
        border-radius: 20px;
        padding: 28px 24px;
        text-align: center;
        box-shadow: 0 24px 60px rgba(0, 0, 0, 0.55);
      }
      .icon {
        width: 220px;
        height: 220px;
        border-radius: 44px;
        object-fit: cover;
        display: block;
        margin: 0 auto 20px;
        box-shadow: 0 12px 32px rgba(0, 0, 0, 0.5);
      }
      .sizes {
        display: flex;
        align-items: flex-end;
        justify-content: center;
        gap: 16px;
        margin: 18px 0 22px;
      }
      .size-item {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 6px;
        font-size: 11px;
        color: #9aa0b0;
      }
      .size-item img {
        display: block;
        object-fit: cover;
        box-shadow: 0 6px 16px rgba(0, 0, 0, 0.45);
      }
      h1 {
        margin: 0 0 6px;
        font-size: 26px;
        letter-spacing: 0.08em;
      }
      .sub {
        margin: 0 0 18px;
        font-size: 12px;
        letter-spacing: 0.14em;
        color: #ff2e63;
        font-weight: 600;
      }
      .note {
        margin: 0;
        padding: 12px 14px;
        background: rgba(11, 15, 26, 0.7);
        border: 1px solid rgba(255, 255, 255, 0.06);
        border-radius: 12px;
        font-size: 12px;
        line-height: 1.5;
        color: #b8c0d3;
        text-align: left;
      }
      code {
        font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
        color: #ffc93c;
        font-size: 11.5px;
      }
    </style>
  </head>
  <body>
    <main class="card">
      <img class="icon" src="/assets/icon.png" alt="NIGHTWIRE Game Icon" />
      <h1>NIGHTWIRE</h1>
      <p class="sub">WAE STUDIO · GODOT 4 PROJECT</p>
      <div class="sizes" aria-label="Icon size preview">
        <div class="size-item">
          <img src="/assets/icon.png" alt="96px icon" width="72" height="72" style="border-radius:16px" />
          <span>72px</span>
        </div>
        <div class="size-item">
          <img src="/assets/icon.png" alt="48px icon" width="48" height="48" style="border-radius:11px" />
          <span>48px</span>
        </div>
        <div class="size-item">
          <img src="/assets/icon.png" alt="24px icon" width="24" height="24" style="border-radius:6px" />
          <span>24px</span>
        </div>
      </div>
      <p class="note">
        Game icon saved at <code>assets/icon.png</code> (1024×1024 PNG) and wired in <code>project.godot</code> with:<br />
        <code>config/icon="res://assets/icon.png"</code><br /><br />
        All existing Godot scenes, scripts, docs, and placeholder assets were left untouched. Open <code>project.godot</code> in Godot 4.3 to run the full game.
      </p>
    </main>
  </body>
</html>
`;

const server = http.createServer((req, res) => {
  const urlPath = (req.url || '/').split('?')[0];

  if (urlPath === '/' || urlPath === '/index.html') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(HTML);
    return;
  }

  if (urlPath.startsWith('/assets/')) {
    const relative = urlPath.slice('/assets/'.length);
    const resolved = path.resolve(ASSETS_DIR, relative);
    if (!resolved.startsWith(ASSETS_DIR + path.sep)) {
      res.writeHead(403, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Forbidden');
      return;
    }
    const ext = path.extname(resolved).toLowerCase();
    const contentType = MIME_TYPES[ext];
    if (!contentType) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not found');
      return;
    }
    fs.readFile(resolved, (err, data) => {
      if (err) {
        res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
        res.end('Not found');
        return;
      }
      res.writeHead(200, {
        'Content-Type': contentType,
        'Cache-Control': 'no-cache',
      });
      res.end(data);
    });
    return;
  }

  res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
  res.end('Not found');
});

server.listen(PORT, HOST, () => {
  console.log(`NIGHTWIRE preview server running at http://${HOST}:${PORT}`);
});
