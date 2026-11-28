# juandelahoz.github.io

Personal website, built with [Quarto](https://quarto.org) and published to GitHub Pages.

## Everyday tasks

**Preview while editing.** In RStudio's Terminal, from this folder:

```
quarto preview
```

The site opens in your browser and updates every time you save a file. Nothing goes online until you commit and push.

**Publish.** Commit and push to `master`. GitHub rebuilds the site in a minute or two (see the Actions tab on GitHub).

| To change… | Edit… |
|---|---|
| The landing page (bio, positions, awards…) | `index.qmd` |
| The contact page | `contact.qmd` |
| The projects on the Projects tab | `data/projects.yml` (images go in `images/`) |
| Publications | `data/citations.bib`, then run `Rscript scripts/bib_to_yml.R` |
| The timeline | `data/timeline.csv`, then run `Rscript scripts/timeline.R` |
| Colors and fonts | `_brand.yml` |
| Spacing, borders, details of the look | `styles.scss` |
| Tabs in the menu, their order, the footer | `_quarto.yml` |
| The CV download | replace the PDF in `files/` (and its name in `_quarto.yml` if it changes) |

## Adding a tab

1. Create a page, e.g. `funding.qmd`:
   ```
   ---
   title: "Funding"
   ---

   Text, images, lists…
   ```
2. Add it to the menu in `_quarto.yml` under `navbar: left`:
   ```
   - href: funding.qmd
     text: Funding
   ```

**A hidden page** (for a QR code, for example): create the page but don't add it to the menu. It is still online at `juandelahoz.github.io/<name>.html`.

**A page with its own look:** put a standalone HTML page or folder in the project and list it under `resources:` in `_quarto.yml`. Quarto copies it as it is. Link to it from the menu with `href: folder/index.html`.

## Folders

```
_quarto.yml        site settings and menu
_brand.yml         colors and fonts
styles.scss        finer details of the look
index.qmd          landing page
projects.qmd       Projects tab (reads data/projects.yml)
publications.qmd   Publications tab (reads data/publications.yml)
contact.qmd        Contact tab
_templates/        layout of the publications list and its filter buttons
data/              citations.bib, publications.yml, projects.yml, timeline.csv
scripts/           bib_to_yml.R, timeline.R
images/            portrait, project figures, timeline.svg
files/             CV PDF
projects/          PDFs linked from project cards
.github/workflows/ publishing instructions for GitHub
```

R packages used by the scripts: `yaml`, `ggplot2`, `svglite`.
