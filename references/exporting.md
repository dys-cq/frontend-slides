# Exporting and Platform Notes

## HTML-first workflow

This skill must always generate and deliver the HTML presentation first.

After HTML delivery, explicitly tell the user:

> Next step, I can also export this HTML deck to PPTX or PDF if you want.

Do not make PPTX the default primary artifact.

## PPTX export

Use the platform-appropriate launcher:

### Windows / PowerShell

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\export-pptx.ps1 .\presentation.html
powershell -ExecutionPolicy Bypass -File .\scripts\export-pptx.ps1 .\presentation.html .\output.pptx
```

### macOS / Linux / bash

```bash
bash scripts/export-pptx.sh ./presentation.html
bash scripts/export-pptx.sh ./presentation.html ./output.pptx
```

## How the PPTX export works

- auto-installs `playwright` and `pptxgenjs` into `.tools/pptx-export` on first use
- auto-installs Playwright Chromium if missing
- starts a local HTTP server for the HTML directory
- disables animations/transitions before capture
- forces each `.slide` into a visible final state
- screenshots each slide and packages those images into a widescreen PPTX

## Why these details matter

A simplified implementation can generate a structurally valid PPTX that still displays incorrectly in PowerPoint/WPS.

Keep these implementation details unchanged unless you re-test export quality:

- screenshot viewport `1600 × 900`
- `deviceScaleFactor: 2`
- disable animations/transitions before capture
- force each slide visible before screenshotting
- preserve slide background handling during PPTX packaging

## Important limitations

- This is a visual-preservation PPTX export, not a native editable PowerPoint reconstruction
- Animations become static final-state slides
- Slides must use `.slide`
- Assets should use relative paths so local HTTP serving resolves them correctly
