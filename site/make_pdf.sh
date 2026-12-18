#!/bin/sh
# make_pdf.sh: makes the PDF version of the project page,
# site/sbnms_sand_lance_project_page.pdf, from index.html.
#
# It prints the page with Chrome's own print engine, so the PDF follows the
# print rules in index.html (the "Printing and the PDF version" block in its
# stylesheet). Links stay clickable in the PDF.
#
# Run it from the repo root after any change to the page, then commit the PDF
# with the page:
#   sh site/make_pdf.sh
#
# On Windows or Linux, set CHROME to the Chrome (or Edge, Chromium) program.

CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
OUT="site/sbnms_sand_lance_project_page.pdf"

"$CHROME" --headless --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="$OUT" \
  "file://$(pwd)/index.html"

echo "wrote $OUT"
