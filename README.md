# astrogewgaw.com

Source for my personal website, built with [Quarto](https://quarto.org) and served from GitHub Pages at <https://astrogewgaw.com>. The blog lives in a [separate repository](https://github.com/astrogewgaw/blog) and is served at <https://astrogewgaw.com/blog>.

## Local preview

```bash
quarto preview
```

## Data

Lists live in `data/` and are shared by the listing pages and the CV, so each item is entered once:

| File | Used by | Contents |
|---|---|---|
| `data/publications.yml` | Publications, CV | **Generated**: don't edit by hand (see below) |
| `data/talks.yml` | Talks, CV | Talks, posters, organised schools and meetings, grouped in the CV by `type` |
| `data/software.yml` | Software, CV | Packages and pipelines |
| `data/education.yml`, `experience.yml`, `visits.yml`, `positions.yml`, `proposals.yml`, `students.yml` | CV | The other CV sections, verbatim |

Strings in these files are Markdown, so links, `*italics*` and `**bold**` work.

### Publications

`publications.bib` (exported from Zotero) is the source of truth. After changing it, regenerate the data:

```bash
python scripts/publications.py   # needs pandoc and PyYAML
```

## CV

The CV comes in two forms, built from the same text:

| File | Output | Contents |
|---|---|---|
| `cv.qmd` | `cv.html` (the CV page) and `cv.pdf` | The full CV, in its original wording |
| `cv-short.qmd` | `cv-short.pdf` | A compact selection of the same text |

Both share their header (name and contact lines) through `_cv.yml`. Their list sections come from `data/` through the `{{< cv ... >}}` shortcode in `_extensions/cv/`, which also holds the PDF template (`typst-template.typ`) and the bundled fonts.

- **Picking the form:** each document's `cv-form` setting (`long` or `short`) tells the shortcode which form to render. The short form never rewords anything; it only leaves things out.
- **What the short form includes:** entries marked `short: true` in the data files, in full. Talks and proposals as PI are listed one per line. Visits, co-I proposals, mentoring and events attended are left out.
- **Previewing:** `quarto preview cv.qmd --to cv-typst` shows the full PDF, and `quarto preview cv-short.qmd` the short one.
- **Last updated:** the date printed in the CV is the build date.
- **Old URL:** after each full render, `scripts/copy-cv.ts` copies `cv.pdf` (the full CV) to `files/CV.pdf`, so the old URL keeps working.

## Deployment

Pushing to `main` runs `.github/workflows/publish.yml`. The workflow renders the site and pushes it to the `gh-pages` branch, which GitHub Pages serves. `CNAME` sets the custom domain.

`post/` holds redirect stubs for the old Hugo blog URLs (`/post/<slug>/`). They point to their new homes under `/blog/posts/`.
