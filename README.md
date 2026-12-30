# Single-Epoch GNSS Integer Ambiguity Resolution with Known Antenna Geometry

Code and manuscript for a single-epoch, phase-only integer ambiguity
resolution method for a rigid four-antenna GNSS array. The known baseline
length bounds each ambiguity to a short interval; the candidates are
evaluated directly and accepted by a chi-square test on the length and
orthogonality of the three baselines. No float solution and no prior attitude
are required.

Manuscript: `paper/main.pdf` (submitted to *Electrica*).

## Layout

| Path | Contents |
|---|---|
| `paper/` | LaTeX source, bibliography and figures (see *Paper layout* below) |
| `code/matlab/` | MATLAB scripts and functions (R2026a; tested with Octave 8.4 for the shared functions) |
| `code/python/` | Independent Python implementation of the validation study and the figure script |
| `code/data/` | Scenario file `sat.mat`, stored noise sequences, ISS TLE |
| `code/output/` | Stored results used in the manuscript |

## Reproducing the tables and figures

| Output | Script | Notes |
|---|---|---|
| Table II (scenario) | `code/matlab/gen_scenario_ephemeris.m` | writes `code/data/sat.mat`; needs the YUMA almanac for day 322 of 2024 |
| Tables III and IV | `code/matlab/gnss_sd_joint_ia.m` | stored noise, `seed = 1` |
| Table VI, Fig. 2 and Fig. 3 data | `code/matlab/gen_sweep.m` | `cfg.run_tail = false` |
| Fig. 2 | `code/python/make_fig_dop_error.py` | reads `code/output/sweep_results.mat` |
| Fig. 3 (sky plots) | `code/python/make_fig_sky.py` | reads `code/output/sweep_results.mat`; `--no-letters` makes the Electrica version |
| Table V (silent failures, 20 000 epochs) | `code/python/study_silent.py` | writes `code/output/study_silent.csv` |
| Table VII (validation test) | `code/python/study_mgt3.py` | writes `code/output/study_mgt3.csv` |
| Table VIII (ablation L / L+O / L+V / L+O+V) | `code/python/study_ablation.py` | writes `code/output/study_ablation.csv` |
| Table IX (mounting errors) | `code/python/study_mounting.py` | writes `code/output/study_mounting.csv` |
| Table X (MC-LAMBDA comparison) | `code/python/study_mclambda.py` (uses `mclambda.py`) | writes `code/output/study_mclambda.csv` |
| Table XII (channel bias, three noise levels) | `code/python/study_bias.py` | writes `code/output/study_bias.csv` |
| Median-DOP triple (Section IV-C text) | `code/python/study_median_dop.py` | writes `code/output/study_median_dop.csv` |
| Cross-check of the Python implementation | `code/python/check_table1.py` | reproduces Tables III and IV from the stored noise |

The Python implementation was cross-checked against the MATLAB pipeline:
on the three-satellite case both give a uniqueness rate of 0.807 at 3 mm,
and the validation statistic of `code/matlab/validate_extra.m` agrees with
`mgt3_study.py` on identical input to a relative difference of 7e-14.

## Scenario

ISS (Zarya), NORAD 25544, TLE epoch 2024-11-17 02:15:22 UTC, propagated with
SGP4 to 07:15:22 UTC. GPS almanac for day 322 of 2024 (YUMA). Selected
satellites PRN 5, 6, 13; baseline DOP 1.770.

## Dependencies

MATLAB with the Aerospace and Navigation toolboxes (`tleread`, `propagateOrbit`,
`gnssconstellation`, `lookangles`), or Octave for the shared functions.
Python 3 with `numpy`, `scipy`, `matplotlib`.

## Paper layout

The manuscript text is kept separate from the journal layout so that it can
be moved to another template without touching the content.

| Path | Role |
|---|---|
| `paper/content/*.tex` | The text: abstract, keywords, highlight lists, Sections I--V, conclusion, both appendices, back matter. Template-independent. |
| `paper/macros.tex` | Math operators and the `\rev` marker used by the content. |
| `paper/main.tex` | IEEEtran driver: class, packages, author block, `\input` of the content files. **This is the submitted layout.** |
| `paper/main-article.tex` | Generic `article`-class driver with the same content; a starting point for any other template. |
| `paper/main-electrica.tex` | Electrica submission driver: anonymized single-column manuscript, tables after the references, figures without panel letters, declarations section. |
| `paper/titlepage-electrica.tex` | Electrica's separate title page (authors, ORCID, corresponding author, funding, AI declaration). |

Build any driver with `latexmk -pdf <driver>.tex`. To adopt a new journal
template, copy `main-article.tex`, replace its preamble and front matter with
the template's, and keep the `\input` lines. The content relies on only a few
layout commands, each defined (or stubbed) in the driver: a `proposition`
theorem environment, a `proof` environment, `\appendices`, `\IEEEPARstart`,
`\bstctlcite` and `\columnwidth` for figure widths.

A Word version can be produced from the article driver with pandoc
(`pandoc main-article.tex --citeproc --bibliography refs.bib -o paper.docx`),
but pandoc cannot convert all of the matrix equations to Word's equation
format and leaves those as LaTeX source; a Word submission therefore needs
the equations checked by hand or inserted as images.

