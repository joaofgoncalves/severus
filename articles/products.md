# Files, names and metadata

Each product is a raster (GeoTIFF) with its metadata next to it. This
guide says what the values mean, how to read the file names, and how to
add your own version, project and contact.

Products are in the folder `products` of your project, and those of
[followed fires](https://joaogoncalves.cc/severus/articles/follow.md) in
`monitor`.

## Values

| In the file | Meaning |
|----|----|
| A whole number | Severity multiplied by 10000. For example, 3500 is 0.35 |
| 0 | A real value: no change |
| No data (-2147483648) | Outside the fires, or no clear image before or after the fire |

Divide by 10000 before you use them:

``` r

rbr <- terra::rast("SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03.tif") / 10000
```

For NBR and most indices, higher values are more severe. Some indices
[have the opposite
sign](https://joaogoncalves.cc/severus/articles/satellites.html#spectral-indices).
What the numbers can and cannot say is in [How severity is
calculated](https://joaogoncalves.cc/severus/articles/methods.html#what-the-values-do-not-say).

The extra layers of `extraLayers` are not multiplied: `DATE` is the
ignition date of the fire in each pixel, in days since 1970-01-01, and
`NPRE` and `NPOST` are the number of clear images before and after it.

## File names

The name says how each file was made:

`SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03.tif`

| Part | Meaning | Where you choose it |
|----|----|----|
| `SEV` | Your code for the project | `projectCode` in [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md) |
| `RBR` | [Severity indicator](https://joaogoncalves.cc/severus/articles/methods.html#from-images-to-severity), or the name of an extra layer | `severityIndicator` |
| `NBR` | [Spectral index](https://joaogoncalves.cc/severus/articles/satellites.html#spectral-indices) | `baseIndex` |
| `S2MSI` | [Satellite](https://joaogoncalves.cc/severus/articles/satellites.html#satellites), here Sentinel-2 | `satCode` |
| `MF2024` | Code of the dataset, and year of the fires | `code` in [`sev_dataset()`](https://joaogoncalves.cc/severus/reference/sev_dataset.md), and `referenceYear` |
| `R003P006` | Time windows, explained below | `preFireRef` and `postFireRef` |
| `32755` | Coordinate system (EPSG code) | `crs` in [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md) |
| `20261223` | Day of the calculation |  |
| `v03` | [Version](#version-of-the-products) | `productVersion` in [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md) |

**Time windows.** In `R003P006`, the window has 3 months (`003`) and
ends 6 months after each fire (`P006`): these are months 4 to 6. The
letter says what it is compared with:

- `R`: the same days of a previous year. This is the default.
- `S`: the months just before the fire (`preFireType = "fixed"`).

**Other endings.** Names do not have every setting, such as the smallest
fire. If a name is already in use by another job, the new files end in
`_J` and the number of the job, so nothing is replaced.

## Metadata

Next to each raster there are three files with the same content:
`.meta.txt` to read, and `.meta.csv` and `.meta.json` for other
programs. They have the satellite images, masks, time windows, formulas,
region, rules for dates, number of fires and version that were used. The
Products page of the app shows them in groups.

## Version of the products

The last part of a file name is the version, such as `v03`. Choose it in
the Setup page of the app, or in the settings:

``` r

config <- sev_config(productVersion = "v04", productVersionFull = "v4.1.0")   # and the other settings
sev_version_check(config)$message
```

|  | Rule | Where |
|----|----|----|
| `productVersion` | `v` and two digits, from `v01` to `v99`: the major version | File name and metadata |
| `productVersionFull` | `v` and three numbers, major.minor.patch. The first is the same as above | Only in the metadata |

Other forms are refused. The version is also compared with the products
of the project: you get a warning if it is lower than the last one or
skips a number.

Use a new version when the method or the burned areas change so much
that the new products should not be mixed with the old ones. It is only
for new jobs, which are calculated again and use quota. Jobs and files
that exist keep their version.

## Project and contact details

The metadata can also say which project a product belongs to, and who to
contact. These five fields are empty until you write them:

| Field in the metadata | Setting | Example |
|----|----|----|
| `ProjectName` | `projectName` | Fires of the Alps |
| `ProjectWebsite` | `projectWebsite` | <https://example.org> |
| `ContactEntity` | `contactEntity` | Fire Ecology Group, Example University |
| `ContactAddress` | `contactAddress` | 1 Example Street, Example City |
| `ContactEmail` | `contactEmail` | <contact@example.org> |

> All are optional. Metadata files go with the products when you share
> them, so **only write what can be public**.

There are three ways to set them. All change the same file,
`severus.yml` in the project folder:

1.  **In the app.** Open the Setup page, then *Project and contact
    details for the metadata*, write them and save.

2.  **In R**, for a project that exists:

    ``` r

    config <- sev_config_read("my-folder/severus.yml")
    config$projectName  <- "Fires of the Alps"
    config$contactEmail <- "contact@example.org"
    sev_config_write(config, "my-folder/severus.yml", overwrite = TRUE)
    ```

    For a new project, they are arguments of
    [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

3.  **In a text editor.** Close the app, open `severus.yml`, and add
    these lines, or change them if they are already there. Save it as
    UTF-8:

    ``` yaml
    projectName: Fires of the Alps
    projectWebsite: https://example.org
    contactEntity: Fire Ecology Group, Example University
    contactAddress: 1 Example Street, Example City
    contactEmail: contact@example.org
    ```

### In products that you already have

The details are used in the products that are made from then on. To
write them in products that you already have, use **Write them there
too** in the same part of the Setup page, or:

``` r

config <- sev_config_read("my-folder/severus.yml")
sev_meta_update(config = config)   # only these fields change; nothing is calculated
```

To remove a detail from those files too, such as an old email, use
`empty = TRUE`. The app always does it, after showing what will be
written.
