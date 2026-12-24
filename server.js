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
        max-width: 560px;
        background: rgba(20, 26, 42, 0.92);
        border: 1px solid rgba(255, 255, 255, 0.08);
        border-radius: 20px;
        padding: 28px 24px;
        text-align: center;
        box-shadow: 0 24px 60px rgba(0, 0, 0, 0.55);
      }
      .icon {
        width: 200px;
        height: 200px;
        border-radius: 0;
        object-fit: cover;
        display: block;
        margin: 0 auto 18px;
        box-shadow: 0 12px 32px rgba(0, 0, 0, 0.5);
      }
      .masks {
        display: grid;
        grid-template-columns: repeat(3, 1fr);
        gap: 12px;
        margin: 14px 0 12px;
      }
      .mask-card {
        border-radius: 12px;
        padding: 12px 8px 10px;
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 8px;
        font-size: 11px;
      }
      .mask-card.dark { background: #101521; color: #9aa0b0; border: 1px solid rgba(255,255,255,0.06); }
      .mask-card.light { background: #eef1f6; color: #2b3140; border: 1px solid rgba(0,0,0,0.08); }
      .adaptive {
        position: relative;
        width: 84px;
        height: 84px;
        overflow: hidden;
        box-shadow: 0 6px 16px rgba(0, 0, 0, 0.35);
      }
      .adaptive.circle { border-radius: 50%; }
      .adaptive.rounded { border-radius: 20px; }
      .adaptive.squircle { border-radius: 28px; }
      .adaptive img {
        position: absolute;
        left: -25%;
        top: -25%;
        width: 150%;
        height: 150%;
        object-fit: cover;
      }
      .sizes {
        display: flex;
        align-items: flex-end;
        justify-content: center;
        gap: 18px;
        margin: 16px 0 18px;
      }
      .size-item {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 6px;
        font-size: 11px;
        color: #9aa0b0;
      }
      .size-item .adaptive { box-shadow: 0 4px 12px rgba(0, 0, 0, 0.45); }
      h1 {
        margin: 0 0 4px;
        font-size: 25px;
        letter-spacing: 0.08em;
      }
      .sub {
        margin: 0 0 16px;
        font-size: 12px;
        letter-spacing: 0.14em;
        color: #ff2e63;
        font-weight: 600;
      }
      .section-label {
        margin: 16px 0 6px;
        font-size: 11px;
        letter-spacing: 0.12em;
        text-transform: uppercase;
        color: #8f98ad;
      }
      .note {
        margin: 0;
        padding: 12px 14px;
        background: rgba(11, 15, 26, 0.7);
        border: 1px solid rgba(255, 255, 255, 0.06);
        border-radius: 12px;
        font-size: 12px;
        line-height: 1.55;
        color: #b8c0d3;
        text-align: left;
      }
      code {
        font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
        color: #ffc93c;
        font-size: 11.2px;
      }
    </style>
  </head>
  <body>
    <main class="card">
      <img class="icon" src="/assets/icon.png" alt="NIGHTWIRE Official Full-Bleed Icon" />
      <h1>NIGHTWIRE</h1>
      <p class="sub">WAE STUDIO · ANDROID LAUNCHER ICON PREVIEW</p>

      <div class="section-label">Adaptive Icon Masks — Dark &amp; Light Launcher</div>
      <div class="masks">
        <div class="mask-card dark">
          <div class="adaptive circle">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="Circle adaptive icon" />
          </div>
          <span>Circle (Dark)</span>
        </div>
        <div class="mask-card dark">
          <div class="adaptive squircle">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="Squircle adaptive icon" />
          </div>
          <span>Squircle (Dark)</span>
        </div>
        <div class="mask-card dark">
          <div class="adaptive rounded">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="Rounded-square adaptive icon" />
          </div>
          <span>Rounded (Dark)</span>
        </div>
        <div class="mask-card light">
          <div class="adaptive circle">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="Circle adaptive icon light" />
          </div>
          <span>Circle (Light)</span>
        </div>
        <div class="mask-card light">
          <div class="adaptive squircle">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="Squircle adaptive icon light" />
          </div>
          <span>Squircle (Light)</span>
        </div>
        <div class="mask-card light">
          <div class="adaptive rounded">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="Rounded-square adaptive icon light" />
          </div>
          <span>Rounded (Light)</span>
        </div>
      </div>

      <div class="section-label">Small Launcher Sizes</div>
      <div class="sizes" aria-label="Icon size preview">
        <div class="size-item">
          <div class="adaptive circle" style="width:72px;height:72px">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="72px icon" />
          </div>
          <span>72px</span>
        </div>
        <div class="size-item">
          <div class="adaptive circle" style="width:48px;height:48px">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="48px icon" />
          </div>
          <span>48px</span>
        </div>
        <div class="size-item">
          <div class="adaptive circle" style="width:36px;height:36px">
            <img src="/assets/icons/android/icon_adaptive_background_432x432.png" alt="" />
            <img src="/assets/icons/android/icon_adaptive_foreground_432x432.png" alt="36px icon" />
          </div>
          <span>36px</span>
        </div>
      </div>

      <p class="note">
        <strong>Project icon:</strong> <code>res://assets/icon.png</code> (1024×1024 RGB PNG, full-bleed)<br />
        <strong>Android preset:</strong> <code>export_presets.cfg</code><br />
        • <code>main_192x192</code> → <code>res://assets/icons/android/icon_192x192.png</code><br />
        • <code>adaptive_foreground_432x432</code> → <code>res://assets/icons/android/icon_adaptive_foreground_432x432.png</code><br />
        • <code>adaptive_background_432x432</code> → <code>res://assets/icons/android/icon_adaptive_background_432x432.png</code><br />
        • Legacy mipmap PNGs generated for <code>mdpi</code> (48) through <code>xxxhdpi</code> (192).<br /><br />
        All existing Godot scenes, scripts, docs, workflows, and placeholder assets were left untouched.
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
