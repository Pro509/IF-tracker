import puppeteer from 'puppeteer';
import { fileURLToPath } from 'url';
import path from 'path';
import fs from 'fs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const htmlFile = `file://${path.join(__dirname, 'wireframes.html')}`;
const outDir = path.join(__dirname, 'screenshots');
fs.mkdirSync(outDir, { recursive: true });

const screens = [
  { id: 'idle',   label: '1-home-idle' },
  { id: 'active', label: '2-home-active' },
  { id: 'stop',   label: '3-stop-sheet' },
  { id: 'start',  label: '4-start-sheet' },
];

const browser = await puppeteer.launch({
  args: ['--no-sandbox', '--disable-setuid-sandbox'],
});
const page = await browser.newPage();
await page.setViewport({ width: 1280, height: 900, deviceScaleFactor: 2 });
await page.goto(htmlFile, { waitUntil: 'networkidle0' });

for (const screen of screens) {
  // Click the nav button for this screen
  await page.evaluate((id) => {
    const btns = document.querySelectorAll('.nav button');
    btns.forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.screen-block').forEach(el => el.classList.remove('visible'));
    // Find button by text content match
    const map = { idle: 0, active: 1, stop: 2, start: 3 };
    btns[map[id]].classList.add('active');
    document.getElementById('screen-' + id).classList.add('visible');
  }, screen.id);

  await new Promise(r => setTimeout(r, 200));

  // Clip around the phone element
  const phoneEl = await page.$(`#screen-${screen.id} .phone`);
  const box = await phoneEl.boundingBox();
  const pad = 40;

  const outPath = path.join(outDir, `${screen.label}.png`);
  await page.screenshot({
    path: outPath,
    clip: {
      x: Math.max(0, box.x - pad),
      y: Math.max(0, box.y - pad),
      width: box.width + pad * 2,
      height: box.height + pad * 2,
    },
  });
  console.log(`✓ ${outPath}`);
}

await browser.close();
console.log('\nAll screenshots saved to ./screenshots/');
