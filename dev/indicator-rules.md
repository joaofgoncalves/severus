# Indices and severity indicators: rules and corrections

Design note, approved by the author and implemented. It follows the assessment of the 17 indices
against the three indicators, and the four answers of the author: `RBR` and `RDT` for the burn
ratios only; a refused pair stops, with a way to insist; a floor in `RDT` of 10% of the width of
the index; DBSI out of the list.

## What is wrong today

| Problem | Effect |
|---|---|
| `RBR` and `RDT` were designed for NBR, and any index can use them | `RBR` of MIRBI has the wrong sign; `RBR` of most indices repeats `DELTA`; `RDT` is unstable where an index passes through zero |
| `RDT` divides by `sqrt(abs(pre))` | infinite at zero, also for NBR in sparse vegetation |
| BAI rises after fire and is not negated | burned areas are negative |
| DBSI does not have the same direction everywhere | no sign is right |
| Only NBR and NDVI leave out negative reflectance | the other indices give wrong values in water, shadow and snow |

## Changes

### 1. Which pairs are accepted (no change in values)

- `DELTA`: every index.
- `RBR` and `RDT`: the four burn ratios, `NBR`, `NBR2`, `NBRSWIR` and `NBRP`.
- Every other index, and the indices of users (`sev_index()`): `DELTA` only.

One constant and one function hold the rule:

```r
SEV_RELATIVE_INDICES <- c("NBR", "NBR2", "NBRSWIR", "NBRP")
sev_indicator_check(baseIndex, severityIndicator, config)   # NULL, or the text of the problem
```

The text is one sentence, the same everywhere:
`RBR was designed for NBR and is not calculated with NDVI: use DELTA (or anyIndicator = TRUE in sev_config()).`

Where it is called:

- `sev_task_generate()` and `sev_monitor_fire()` stop with it.
- `sev_task_check()` gives it as a problem, so the app shows it with the others.
- The app: when the index is not a burn ratio, the indicator lists offer `DELTA` only, with one
  line below the field that says why. Nothing to dismiss, no window.

To insist: `sev_config(anyIndicator = TRUE)`. It is written in the settings of the job. It does
not change values, so it is not part of what makes a job the same as another.

There are no other warnings. TCTB (weak for severity) and TCTW (forest only) are said in the
guide and in the help of the index field, not as warnings.

Why the four burn ratios, and not NBR alone. By algebra, with reflectance that is not
negative (change 3), all four stay between -1 and 1, so `pre + 1.001` is never below 0.001 and
`RBR` cannot change sign; with the floor `RDT` is finite. What they gain differs. In 821 groups
of pixels of the assessment, the dependence of the result on the vegetation before the fire
(rank correlation with NDVI, lower is better) was:

| Index | `DELTA` | `RBR` | `RDT` |
|---|---|---|---|
| NBR | 0.28 | 0.17 | 0.10 |
| NBRP | 0.29 | 0.22 | 0.19 |
| NBR2 | 0.23 | 0.20 | 0.15 |
| NBRSWIR | 0.17 | 0.15 | 0.12 |

So both do what they are for in the four, most for NBR and least for NBRSWIR, where `RBR` is
close to `DELTA`. The cases of wrong sign that the assessment found for `RBR` of NBR2 (up to
5.6% of the pixels of one group) need an index outside -1 to 1, which only negative reflectance
gives: change 3 removes them. None of the four is harmful, so the four are kept.

### 2. Floor in `RDT` (changes values near zero)

```r
img = ee$Image$divide(delta, ee$Image$sqrt(ee$Image$abs(preFire)$max(floor)))
```

`floor` is 10% of the change of the index at a full burn (median of the satellites, from the
assessment): NBR 0.07, NBRP 0.05, NBR2 0.03, NBRSWIR 0.02. With `anyIndicator`, other indices
get 0.001. Kept as `SEV_RDT_FLOOR`, next to the rule.

Effect for NBR: pixels with NBR before the fire between -0.07 and 0.07 (sparse vegetation,
bare soil). The largest possible value of `RDT` goes from infinite to about 7.5 (75,000 in the
file, which fits). All other pixels keep their exact values.

### 3. Negative reflectance left out in every index (changes pixels that are wrong today)

In `sev_gee_severity()`, before the index: pixels with a negative value in a band that the
index uses are masked. `normalizedDifference()` already does exactly this, so **NBR and NDVI
keep every value**. Zero is not masked, to stay equal to them.

### 4. BAI negated, DBSI removed (changes the sign of BAI)

- `sev_calc_bai()` gets `-1 * (...)`, with the same note as MIRBI. Formula in the metadata too.
- DBSI leaves `SEV_INDICES`, the lookup, the metadata and the app. `sev_calc_dbsi()` is removed
  with its help page, and the news say how to get the index back with `sev_index()`. A job of
  an older project that has DBSI stops with a message that says this.

### 5. Versions

- Products: the default `productVersion` goes from `v03` to `v01`. The package is independent
  of SeverusPT and its numbers; users choose where to start. Projects that are saved keep theirs.
- Package: the changes go to the development version; the number is chosen at the release.
- Metadata: formula of `RDT` with the floor (`sev_indicator_formula()`), formula of BAI.

### 6. Documentation, in the same change

`methods.Rmd` (which indicator with which index, the floor, the mask), `satellites.Rmd` (list of
indices), `?sev_index`, `?sev_config`, `SEV_APP_HELP` (index and indicator fields), `README.md`
if it lists DBSI, `NEWS.md`, `CLAUDE.md` (product conventions, adding an index), `ROADMAP.md`.

## What does not change

- `DELTA` and `RBR`: formulas untouched. `RBR`, `RDT` away from zero and `DELTA` of NBR: same
  values, pixel by pixel.
- Composites, windows, dates, batches, the job engine, file names (except the version).
- No new indicator. The family of the assessment (`BSD`, `BSR`) stays out.

## Tests

- Offline graph (`helper-ee.R`): `DELTA` and `RBR` of NBR are the same graph as before; `RDT`
  differs only by the `max()`; the mask appears for formula indices and not twice for NBR.
- `sev_indicator_check()`: every index and indicator, user indices, `anyIndicator`.
- `sev_task_generate()`, `sev_task_check()`, `sev_monitor_fire()` and the app
  (`shiny::testServer()`): refused pair, and the list with `DELTA` only.
- Metadata formula against the calculated one (the test that exists), for BAI and `RDT`.
- A job with DBSI from an older database.
- Live, with your yes: one small fire, `RDT` and `DELTA` of NBR and `DELTA` of BAI, compared
  with the same fire in version 1.1.0 (a few EECU-minutes).

## Decisions of the author

1. The four burn ratios, if they hold when looked at critically: they do (change 1).
2. The setting is `anyIndicator`.
3. The default `productVersion` is `v01`.
4. Branch `indicator-rules`, from `region-file-and-selection`.
