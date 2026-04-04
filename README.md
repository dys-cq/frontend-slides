# frontend-slides

HTML-first presentation skill for OpenClaw.

Generate polished HTML slide decks first, then optionally export them to **PPTX** or **PDF**.

## Workflow

1. Generate the presentation as a self-contained HTML file
2. Review / edit the HTML deck
3. Optionally export to:
   - **PPTX**
   - **PDF**
   - deployed web URL

## Important behavior

- Primary output is always **HTML first**
- PPTX export is a follow-up step, not the default artifact
- PPTX export preserves the visual appearance of the HTML deck by screenshotting each `.slide` and packaging the images into a real `.pptx`

## Repo structure

- `SKILL.md` — agent instructions
- `references/exporting.md` — export and platform notes
- `scripts/` — helper scripts

## PPTX export

### Windows / PowerShell

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\export-pptx.ps1 .\presentation.html
powershell -ExecutionPolicy Bypass -File .\scripts\export-pptx.ps1 .\presentation.html .\output.pptx
```

### bash / WSL / Git Bash

```bash
bash scripts/export-pptx.sh ./presentation.html
bash scripts/export-pptx.sh ./presentation.html ./output.pptx
```

Behavior:

- **Windows Git Bash / MSYS / Cygwin** automatically forward to the PowerShell exporter
- **WSL** automatically forwards to the PowerShell exporter for stable Chromium/PPTX generation
- **true macOS / Linux** use the native bash + node + playwright path

## PDF export

```bash
bash scripts/export-pdf.sh ./presentation.html
bash scripts/export-pdf.sh ./presentation.html ./output.pdf
```

## Dependency handling

The export scripts automatically install missing runtime dependencies when needed:

- `playwright`
- `pptxgenjs`
- Playwright Chromium

Runtime dependencies are installed into `.tools/`, which is ignored by git.

## Notes

- Slides must use the `.slide` class
- Relative asset paths are recommended
- PPTX export is visual-preservation export, not semantic editable PowerPoint reconstruction

## Packaging

This skill passes `skill-creator` packaging validation.

Example packaged artifact:

- `dist/frontend-slides.skill`
