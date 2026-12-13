#show: doc => cv(
$if(cv.name)$
  name: [$cv.name$],
$endif$
$if(cv.tagline)$
  tagline: [$cv.tagline$],
$endif$
  contacts: ($for(cv.contacts)$[$cv.contacts$], $endfor$),
$if(date)$
  updated: [$date$],
$endif$
$if(fontsize)$
  fontsize: $fontsize$,
$endif$
  doc,
)
