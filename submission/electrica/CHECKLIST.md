# Electrica submission package

Built from `paper/main-electrica.tex` and `paper/titlepage-electrica.tex`
(`latexmk -pdf`). Re-run the build and copy the PDFs here after any change.

## Files in this folder
| File | Status |
|---|---|
| `Manuscript.pdf` | anonymized manuscript; tables after references, figure legends at the end |
| `Title Page.pdf` | fill in the bracketed fields in `titlepage-electrica.tex` first (degrees, ORCID, address, phone, funding) |
| `figures/Figure1.png` … `Figure3.png` | 600 / 400 / 400 dpi PNG, no panel letters |

## Still to obtain or write (not in the repository)
- [ ] Copyright Agreement and Acknowledgement of Authorship Form (journal website), signed
- [ ] ICMJE conflict-of-interest form, one per author (icmje.org)
- [ ] Biography page: short biography and photograph of each author
- [ ] Decide on the 5,000-word limit (body is about 6,800 words excluding abstract, references, tables and legends)
- [ ] Disclose any prior conference presentation (event, date, place)

## Resubmission
Mark changed text with `\rev{...}` in `paper/content/*.tex`, set `\showrevtrue`
in `paper/macros.tex`, and rebuild `main-electrica.tex` to produce the
"Highlighted Manuscript with corrections"; rebuild with `\showrevfalse` for
the clean copy.
