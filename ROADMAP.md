# Roadmap

`severus` 1.2.0 is complete. This page says where the package is and what could come next. How it got here, with the decisions and their reasons, is in [`dev/roadmap-1.0.md`](dev/roadmap-1.0.md). Version 1.1.0 did not change the calculation. Version 1.2.0 did, after an assessment of the indices and indicators ([`dev/indicator-rules.md`](dev/indicator-rules.md)): `RBR` and `RDT` are for the burn ratios, `RDT` has a floor, negative reflectance is left out, BAI is positive for burned areas and DBSI left the package; the app renews an expired login. The guides are on a website and inside the package. The app says what it is doing, and which part is done at Google ([`dev/app-messages.md`](dev/app-messages.md)), and lists the recent projects.

## Aim

Burn severity maps for **any geography, any burned area dataset and any scale**: one fire followed for years, or catalogues with thousands of fires.

## Principles

1. **No geography in the code.** Region, projection, dataset, dates and names come from the user.
2. **Any dated polygons work.** Named datasets are helpers, not special cases.
3. **Any size.** The same call works for 1 or 100,000 fires.
4. **Any user and computer.** No fixed paths, accounts or buckets.
5. **Any fire regime.** Both hemispheres, seasons that cross the new year, clouds and snow.
6. **Each fire has its own dates.** All fires have the same period after their own ignition date.
7. **Rasters come first.** Tables, plots and controls are optional and do not change them.

## What is ready

| Part | State |
|---|---|
| Settings, setup and login | Done |
| Calculation, with one export for all indicators, in batches | Done |
| Job engine, with recovery and quota | Done |
| Burned areas from files, assets and public datasets | Done |
| Following single fires, with metrics and an unburned area | Done |
| App | Done |
| HLS and VIIRS, and indices of the user | Done |
| Guides, help and website | Done |
| Rules for indices and indicators (`dev/indicator-rules.md`) | Done |

## Known limits

- The Landsat 5 and 7 adjustment (`LTH`) uses one equation for each band, made with images of the United States.
- Composites are always medians.
- Google Cloud Storage was tested only with stand-ins, never with a real bucket.
- Severity was compared between satellites, not with measurements in the field.
- The tests on GitHub do not connect to Google. `test-live.R` does, only on request.

## Possible next steps

Nothing here is decided. Each one needs the agreement of the author before work starts, and changes of the core calculation need a design note first.

| Idea | Why | Uses quota? |
|---|---|---|
| Compare with field data, such as CBI plots, in several regions | Shows how well the values say what happened on the ground | Yes |
| Test Google Cloud Storage with a real bucket | The only route without a live test | Yes, a little, and storage costs |
| Test the Landsat adjustment in more regions, or let users give their own | Long series join sensors | Yes |
| Tables of severity for all fires of a catalogue | They exist now only for followed fires | No |
| Other composites, such as the mean or the clearest image | Some regions have few images. Changes the core | Yes |
| Send the package to CRAN | Easier to install | No |
| Use the Earth Engine library of Python directly | Less dependence on `rgee` | A little |
