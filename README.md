# astrogewgaw.com

Source for my personal website, built with [Quarto](https://quarto.org) and served from GitHub Pages at <https://astrogewgaw.com>. The blog lives in a [separate repository](https://github.com/astrogewgaw/blog) and is served at <https://astrogewgaw.com/blog>.

## Local preview

```bash
quarto preview
```

## Publications

`publications.bib` (exported from Zotero) is the source of truth. After changing it, regenerate the listing data:

```bash
python scripts/publications.py   # needs pandoc and PyYAML
```

## Deployment

Pushing to `main` runs `.github/workflows/publish.yml`. The workflow renders the site and pushes it to the `gh-pages` branch, which GitHub Pages serves. `CNAME` sets the custom domain.

`post/` holds redirect stubs for the old Hugo blog URLs (`/post/<slug>/`). They point to their new homes under `/blog/posts/`.
