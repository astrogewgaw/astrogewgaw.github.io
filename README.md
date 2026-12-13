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
| `data/education.yml`, `experience.yml`, `visits.yml`, `positions.yml`, `proposals.yml`, `students.yml` | CV | The other CV sections |

Strings in these files are Markdown, so links, `*italics*` and `**bold**` work.

### Publications

`publications.bib` (exported from Zotero) is the source of truth. After changing it, regenerate the data:

```bash
python scripts/publications.py   # needs pandoc and PyYAML
```

## CV

`cv.qmd` renders twice: to `cv.html`, a page on the site, and to `cv.pdf`, built with Typst. Its list sections come from `data/` through the `{{< cv ... >}}` shortcode in `_extensions/cv/`, which also holds the PDF template (`typst-template.typ`) and the bundled fonts. On the web, the entry styles live in `theme.scss`.

- **Preview** the PDF with `quarto preview cv.qmd --to cv-typst`; render both with `quarto render cv.qmd`.
- **Last updated:** the date in the CV is the date it was built.
- **Old URL:** after each full render, `scripts/copy-cv.ts` copies `cv.pdf` to `files/CV.pdf`, so the old URL still works.

## Deployment

Pushing to `main` runs `.github/workflows/publish.yml`. The workflow renders the site and pushes it to the `gh-pages` branch, which GitHub Pages serves. `CNAME` sets the custom domain.

`post/` holds redirect stubs for the old Hugo blog URLs (`/post/<slug>/`). They point to their new homes under `/blog/posts/`.
