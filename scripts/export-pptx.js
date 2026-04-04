#!/usr/bin/env node
const fs = require('fs');
const path = require('path');
const http = require('http');
const { chromium } = require(path.join(process.argv[3], 'node_modules', 'playwright'));
const PptxGenJS = require(path.join(process.argv[3], 'node_modules', 'pptxgenjs'));

async function main() {
  const inputPath = path.resolve(process.argv[2]);
  const toolsDir = path.resolve(process.argv[3]);
  const requestedOutput = process.argv[4] ? path.resolve(process.argv[4]) : '';

  if (!fs.existsSync(inputPath)) throw new Error(`HTML file not found: ${inputPath}`);

  const htmlDir = path.dirname(inputPath);
  const htmlFile = path.basename(inputPath);
  const baseName = path.basename(inputPath, path.extname(inputPath));
  const outputPath = requestedOutput || path.join(htmlDir, `${baseName}.pptx`);
  const tmpDir = path.join(htmlDir, `${baseName}-pptx-export`);
  fs.mkdirSync(tmpDir, { recursive: true });

  const server = http.createServer((req, res) => {
    const reqPath = decodeURIComponent((req.url || '/').split('?')[0]);
    const relative = reqPath === '/' ? htmlFile : reqPath.replace(/^\//, '');
    const safePath = path.normalize(path.join(htmlDir, relative));
    if (!safePath.startsWith(htmlDir)) {
      res.writeHead(403);
      res.end('Forbidden');
      return;
    }
    fs.readFile(safePath, (err, data) => {
      if (err) {
        res.writeHead(404);
        res.end('Not found');
        return;
      }
      res.writeHead(200);
      res.end(data);
    });
  });

  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const port = server.address().port;
  const url = `http://127.0.0.1:${port}/${encodeURIComponent(htmlFile)}`;

  const browser = await chromium.launch({ headless: true });
  const page = await browser.newPage({ viewport: { width: 1600, height: 900 }, deviceScaleFactor: 2 });
  await page.goto(url, { waitUntil: 'networkidle' });
  await page.addStyleTag({
    content: 'html{scroll-behavior:auto !important;} .slide{scroll-snap-align:none !important;} *{animation:none !important; transition:none !important;}'
  });
  await page.waitForTimeout(1000);

  const slides = page.locator('.slide');
  const slideCount = await slides.count();
  if (!slideCount) throw new Error('0 slides found. This exporter expects elements with class="slide".');

  const files = [];
  for (let i = 0; i < slideCount; i++) {
    const slideEl = slides.nth(i);
    await slideEl.evaluate(el => el.classList.add('visible'));
    const imgPath = path.join(tmpDir, `slide-${String(i + 1).padStart(2, '0')}.png`);
    await slideEl.screenshot({ path: imgPath });
    files.push(imgPath);
  }

  await browser.close();
  server.close();

  const pptx = new PptxGenJS();
  pptx.layout = 'LAYOUT_WIDE';
  pptx.author = 'OpenClaw frontend-slides';
  pptx.subject = 'Exported from HTML slides';
  pptx.title = baseName;
  pptx.company = 'OpenClaw';
  pptx.lang = 'zh-CN';

  for (const file of files) {
    const slide = pptx.addSlide();
    slide.background = { color: '07111F' };
    slide.addImage({ path: file, x: 0, y: 0, w: 13.333, h: 7.5 });
  }

  await pptx.writeFile({ fileName: outputPath });
  console.log(JSON.stringify({ slideCount, outputPath, tmpDir }, null, 2));
}

main().catch(err => {
  console.error(err.stack || String(err));
  process.exit(1);
});
