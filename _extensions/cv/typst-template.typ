// CV template: a single-column academic layout with right-aligned dates.

#let cv-accent = rgb("#1d4e73")
#let cv-muted = luma(95)

// One CV entry: content on the left, date (if any) right-aligned.
#let cv-entry(date: none, body) = block(
  above: 0.62em,
  below: 0.62em,
  grid(
    columns: (1fr, 8.8em),
    column-gutter: 1.2em,
    body,
    if date != none and date != [] {
      align(right, text(size: 0.9em, fill: cv-muted, date))
    },
  ),
)

#let cv(
  name: none,
  tagline: none,
  contacts: (),
  updated: none,
  font: ("Reddit Sans",),
  heading-font: ("Lora",),
  fontsize: 10pt,
  doc,
) = {
  set document(title: [#name — Curriculum vitae], author: if name != none { repr(name) } else { "" })
  set page(
    paper: "a4",
    margin: (x: 1.8cm, top: 1.6cm, bottom: 1.8cm),
    footer: context {
      set text(size: 8pt, fill: cv-muted)
      grid(
        columns: (1fr, auto),
        [#name · Curriculum vitae#if updated != none [ · Updated #updated]],
        counter(page).display("1 / 1", both: true),
      )
    },
  )
  set text(font: font, size: fontsize, lang: "en", region: "GB", hyphenate: false)
  set par(justify: true, leading: 0.55em, spacing: 0.55em)
  set list(indent: 0.4em, body-indent: 0.6em, spacing: 0.6em, marker: text(fill: cv-accent, [•]))
  set enum(indent: 0.2em, body-indent: 0.6em, spacing: 0.6em)
  show link: set text(fill: cv-accent)
  show raw: set text(size: 1.05em)

  show heading.where(level: 1): it => block(above: 1.35em, below: 0.7em, sticky: true)[
    #set text(font: heading-font, size: 1.05em, weight: "semibold", fill: cv-accent, tracking: 0.07em)
    #upper(it.body)
    #v(-0.55em)
    #line(length: 100%, stroke: 0.5pt + cv-accent)
  ]
  show heading.where(level: 2): it => block(above: 1em, below: 0.6em, sticky: true,
    text(font: heading-font, style: "italic", weight: "semibold", size: 1em, it.body))

  // Header: name and contact lines.
  block(below: 1.3em)[
    #text(font: heading-font, size: 2.3em, weight: "semibold", name)
    #if tagline != none {
      v(-0.2em)
      text(size: 1.1em, fill: cv-muted, tagline)
    }
    #v(0.1em)
    #set text(size: 0.9em)
    #stack(spacing: 0.45em, ..contacts)
  ]

  doc
}
