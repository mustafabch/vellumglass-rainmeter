import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT) || 3000;
const HOST = '0.0.0.0';

const MIME = {
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
};

const TRACKED_FILES = [
  'skins/Music Player/MusicPlayer.ini',
  'skins/Music Player/PlayerControl.lua',
  'skins/Calendar/CalendarShoutEase.ini',
  'skins/Calendar/CScript.lua',
  '@Resources/GlassBackdrop.inc',
  '@Resources/GlassCard.inc',
  '@Resources/Variables.inc',
  'skins/Settings/PickColor.ps1',
  'skins/Settings/SettingsHelper.lua',
  'skins/Settings/Settings.ini',
  'skins/Prayer/PrayerTimes.lua',
  'skins/Prayer/PrayerTimes.ini',
  'skins/TaskbarStrip/TaskbarStrip.lua',
  'skins/Weather/WeatherCache.inc',
  'skins/Weather/WeatherCache.lua',
  'skins/Weather/WeatherWidget.ini',
];

function parseIniVariables(relPath) {
  const full = path.join(ROOT, relPath);
  if (!fs.existsSync(full)) return {};
  const text = fs.readFileSync(full, 'utf8').replace(/^\uFEFF/, '');
  const vars = {};
  for (const rawLine of text.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith(';') || line.startsWith('[')) continue;
    const eq = line.indexOf('=');
    if (eq === -1) continue;
    vars[line.slice(0, eq).trim()] = line.slice(eq + 1).trim();
  }
  return vars;
}

function checkFileEncoding(relPath) {
  const full = path.join(ROOT, relPath);
  if (!fs.existsSync(full)) return { path: relPath, exists: false };
  const buf = fs.readFileSync(full);
  const bom = buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf;
  const text = buf.toString('utf8');
  const crlf = (text.match(/\r\n/g) || []).length;
  const lf = (text.match(/(?<!\r)\n/g) || []).length;
  const ext = path.extname(relPath).toLowerCase();
  const expectBom = ext !== '.lua';
  const expectCrlf = ext !== '.lua';
  const ok = bom === expectBom && (expectCrlf ? lf === 0 && crlf > 0 : crlf === 0 && lf > 0);
  return {
    path: relPath,
    exists: true,
    bom,
    eol: crlf > 0 && lf === 0 ? 'CRLF' : lf > 0 && crlf === 0 ? 'LF' : 'MIXED',
    bytes: buf.length,
    ok,
  };
}

function parsePresetsFromLua() {
  const full = path.join(ROOT, 'skins/Settings/SettingsHelper.lua');
  if (!fs.existsSync(full)) return [];
  const src = fs.readFileSync(full, 'utf8');
  const blockMatch = src.match(/local PRESETS = \{([\s\S]*?)\n\}/);
  if (!blockMatch) return [];
  const presets = [];
  const entryRe = /(\w+)\s*=\s*\{([^}]+)\}/g;
  let m;
  while ((m = entryRe.exec(blockMatch[1])) !== null) {
    const id = m[1];
    const body = m[2];
    const get = (key) => {
      const km = body.match(new RegExp(`${key}\\s*=\\s*'?([^',\\n]+)'?`));
      return km ? km[1].trim() : '';
    };
    presets.push({
      id,
      themeMode: get('ThemeMode'),
      bgRgb: get('ColorBgRGB'),
      surfaceRgb: get('ColorSurfaceRGB'),
      strokeRgb: get('ColorStrokeRGB'),
      textRgb: get('ColorTextRGB'),
      subTextRgb: get('ColorSubTextRGB'),
      accentRgb: get('ColorAccentRGB'),
      bgAlpha: Number(get('BgAlpha') || 120),
      strokeAlpha: Number(get('StrokeAlpha') || 60),
      blurStrength: Number(get('BlurStrength') || 45),
      cornerRadius: Number(get('CornerRadius') || 24),
    });
  }
  return presets;
}

function buildState() {
  return {
    variables: parseIniVariables('@Resources/Variables.inc'),
    weatherCache: parseIniVariables('skins/Weather/WeatherCache.inc'),
    presets: parsePresetsFromLua(),
    files: TRACKED_FILES.map(checkFileEncoding),
  };
}

function escapeHtml(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function renderHtml(state) {
  const v = state.variables;
  const bgRgb = v.ColorBgRGB || '16,22,34';
  const strokeRgb = v.ColorStrokeRGB || '148,175,214';
  const textRgb = v.ColorTextRGB || '236,242,255';
  const subRgb = v.ColorSubTextRGB || '174,190,218';
  const accentRgb = v.ColorAccentRGB || '56,189,248';
  const bgAlpha = Math.max(0.2, Math.min(0.9, Number(v.BgAlpha || 120) / 255)).toFixed(2);
  const strokeAlpha = Math.max(0.1, Math.min(0.8, Number(v.StrokeAlpha || 70) / 255)).toFixed(2);

  const presetCards = state.presets
    .map(
      (p) => `
      <div class="preset-card" style="background:rgba(${escapeHtml(p.bgRgb)},${(p.bgAlpha / 255).toFixed(2)});border-color:rgba(${escapeHtml(p.strokeRgb)},${Math.max(0.25, p.strokeAlpha / 255).toFixed(2)});color:rgb(${escapeHtml(p.textRgb)});border-radius:${Math.min(p.cornerRadius, 20)}px;">
        <div class="preset-head">
          <strong>${escapeHtml(p.id)}</strong>
          <span class="badge" style="background:rgba(${escapeHtml(p.accentRgb)},0.2);color:rgb(${escapeHtml(p.accentRgb)});border:1px solid rgba(${escapeHtml(p.accentRgb)},0.55)">${escapeHtml(p.themeMode)}</span>
        </div>
        <div class="preset-swatches">
          <span title="Bg ${escapeHtml(p.bgRgb)}" style="background:rgb(${escapeHtml(p.bgRgb)})"></span>
          <span title="Surface ${escapeHtml(p.surfaceRgb)}" style="background:rgb(${escapeHtml(p.surfaceRgb)})"></span>
          <span title="Stroke ${escapeHtml(p.strokeRgb)}" style="background:rgb(${escapeHtml(p.strokeRgb)})"></span>
          <span title="Text ${escapeHtml(p.textRgb)}" style="background:rgb(${escapeHtml(p.textRgb)})"></span>
          <span title="Accent ${escapeHtml(p.accentRgb)}" style="background:rgb(${escapeHtml(p.accentRgb)})"></span>
        </div>
        <div class="preset-meta" style="color:rgb(${escapeHtml(p.subTextRgb)})">
          α ${p.bgAlpha}/255 · Blur ${p.blurStrength}% · R ${p.cornerRadius}px
        </div>
      </div>`
    )
    .join('');

  const fileRows = state.files
    .map(
      (f) => `
      <tr>
        <td class="mono">${escapeHtml(f.path)}</td>
        <td>${f.bom ? 'UTF-8 BOM' : 'UTF-8'}</td>
        <td>${escapeHtml(f.eol || '—')}</td>
        <td class="${f.ok ? 'ok' : 'warn'}">${f.ok ? 'PASS' : 'CHECK'}</td>
      </tr>`
    )
    .join('');

  const prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']
    .map((name) => {
      const val = Number(v['PrayerOffset' + name] || 0);
      const label = val > 0 ? `+${val}m` : `${val}m`;
      return `<div class="kv"><span>${name}</span><strong class="accent">${escapeHtml(label)}</strong></div>`;
    })
    .join('');

  const allOk = state.files.every((f) => f.ok);

  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>VellumGlass Rainmeter Suite</title>
  <style>
    :root {
      --bg: rgba(${escapeHtml(bgRgb)}, ${bgAlpha});
      --stroke: rgba(${escapeHtml(strokeRgb)}, ${strokeAlpha});
      --text: rgb(${escapeHtml(textRgb)});
      --sub: rgb(${escapeHtml(subRgb)});
      --accent: rgb(${escapeHtml(accentRgb)});
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      min-height: 100vh;
      font-family: system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
      color: var(--text);
      background:
        radial-gradient(900px 520px at 15% 10%, rgba(${escapeHtml(accentRgb)}, 0.24), transparent 60%),
        radial-gradient(800px 480px at 85% 90%, rgba(129, 140, 248, 0.22), transparent 60%),
        linear-gradient(135deg, #090d16 0%, #11192a 55%, #0c1220 100%);
      padding: 28px 20px 48px;
    }
    .wrap { max-width: 1080px; margin: 0 auto; display: grid; gap: 18px; }
    .glass {
      background: var(--bg);
      backdrop-filter: blur(18px);
      border: 1px solid var(--stroke);
      border-radius: 22px;
      padding: 20px 22px;
    }
    header { display: flex; justify-content: space-between; align-items: center; gap: 16px; flex-wrap: wrap; }
    h1 { margin: 0; font-size: 24px; letter-spacing: -0.02em; }
    .sub { color: var(--sub); font-size: 13px; margin-top: 4px; }
    .status-pill {
      padding: 6px 12px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 600;
      background: rgba(${escapeHtml(accentRgb)}, 0.16);
      border: 1px solid rgba(${escapeHtml(accentRgb)}, 0.45);
      color: var(--accent);
    }
    h2 { margin: 0 0 12px; font-size: 15px; color: var(--text); }
    .grid-2 { display: grid; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); gap: 16px; }
    .presets { display: grid; grid-template-columns: repeat(auto-fit, minmax(210px, 1fr)); gap: 12px; }
    .preset-card { border: 1px solid; padding: 14px; backdrop-filter: blur(12px); }
    .preset-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px; font-size: 13px; }
    .badge { font-size: 11px; padding: 2px 8px; border-radius: 999px; }
    .preset-swatches { display: flex; gap: 6px; margin-bottom: 10px; }
    .preset-swatches span { width: 22px; height: 22px; border-radius: 7px; border: 1px solid rgba(255,255,255,0.22); }
    .preset-meta { font-size: 11px; }
    .covers { display: flex; gap: 18px; flex-wrap: wrap; }
    .cover-item { display: flex; flex-direction: column; align-items: center; gap: 8px; font-size: 12px; color: var(--sub); }
    .cover-item img { width: 96px; height: 96px; border-radius: 16px; border: 1px solid var(--stroke); object-fit: cover; }
    .kv-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(110px, 1fr)); gap: 10px; }
    .kv { background: rgba(255,255,255,0.04); border: 1px solid rgba(255,255,255,0.08); border-radius: 12px; padding: 10px 12px; display: flex; justify-content: space-between; font-size: 13px; }
    .accent { color: var(--accent); }
    table { width: 100%; border-collapse: collapse; font-size: 12px; }
    th, td { text-align: left; padding: 8px 10px; border-bottom: 1px solid rgba(255,255,255,0.07); }
    th { color: var(--sub); font-weight: 600; }
    .mono { font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 11.5px; }
    .ok { color: #34d399; font-weight: 700; }
    .warn { color: #fbbf24; font-weight: 700; }
  </style>
</head>
<body>
  <div class="wrap">
    <div class="glass">
      <header>
        <div>
          <h1>VellumGlass Rainmeter Suite</h1>
          <div class="sub">Read-only web inspector for Windows Rainmeter skins · Active preset: <strong>${escapeHtml(v.ActivePreset || 'None')}</strong> · Mode: <strong>${escapeHtml(v.BlurType || 'Wallpaper')}</strong></div>
        </div>
        <div class="status-pill">${allOk ? '16/16 Files Encoding Verified' : 'Check File Encoding'}</div>
      </header>
    </div>

    <div class="glass">
      <h2>Glass &amp; Brand Presets (live from SettingsHelper.lua)</h2>
      <div class="presets">${presetCards}</div>
    </div>

    <div class="grid-2">
      <div class="glass">
        <h2>Music Player Fallback Assets</h2>
        <div class="covers">
          <div class="cover-item">
            <img src="/assets/Images/astronaut.png" alt="Idle artwork" />
            <span>Idle (astronaut.png)</span>
          </div>
          <div class="cover-item">
            <img src="/assets/Images/cover-missing.png" alt="Missing artwork" />
            <span>Missing Art (cover-missing.png)</span>
          </div>
        </div>
      </div>

      <div class="glass">
        <h2>Prayer Offsets &amp; Weather Cache</h2>
        <div class="kv-grid">${prayers}</div>
        <div class="sub" style="margin-top:12px;">
          Location: <strong>${escapeHtml(v.Location || '—')}</strong> · Cached Temp: <strong>${escapeHtml(state.weatherCache.CachedTemp || '--')}°</strong> · Icon: <span class="mono">${escapeHtml(state.weatherCache.CachedIcon || 'not-available')}</span>
        </div>
      </div>
    </div>

    <div class="glass">
      <h2>Encoding &amp; EOL Audit (Phase 2 Files)</h2>
      <div style="overflow-x:auto;">
        <table>
          <thead><tr><th>File</th><th>Encoding</th><th>Line Ending</th><th>Status</th></tr></thead>
          <tbody>${fileRows}</tbody>
        </table>
      </div>
    </div>
  </div>
</body>
</html>`;
}

const resourcesRoot = path.resolve(ROOT, '@Resources');

const server = http.createServer((req, res) => {
  const urlPath = decodeURIComponent((req.url || '/').split('?')[0]);

  if (urlPath === '/api/state') {
    const body = JSON.stringify(buildState(), null, 2);
    res.writeHead(200, { 'Content-Type': 'application/json; charset=utf-8' });
    res.end(body);
    return;
  }

  if (urlPath.startsWith('/assets/')) {
    const rel = urlPath.slice('/assets/'.length);
    const resolved = path.resolve(resourcesRoot, rel);
    if (!resolved.startsWith(resourcesRoot + path.sep) || !fs.existsSync(resolved) || fs.statSync(resolved).isDirectory()) {
      res.writeHead(404);
      res.end('Not found');
      return;
    }
    const ext = path.extname(resolved).toLowerCase();
    res.writeHead(200, { 'Content-Type': MIME[ext] || 'application/octet-stream' });
    fs.createReadStream(resolved).pipe(res);
    return;
  }

  if (urlPath === '/' || urlPath === '/index.html') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(renderHtml(buildState()));
    return;
  }

  res.writeHead(404);
  res.end('Not found');
});

server.listen(PORT, HOST, () => {
  console.log(`VellumGlass inspector running at http://${HOST}:${PORT}`);
});
