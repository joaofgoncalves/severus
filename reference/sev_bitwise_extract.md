# Extracts bits from a numeric value using bitwise operations

This function performs bitwise operations to extract a range of bits
from a numeric value. It can extract a single bit or a range of bits
specified by the start and end positions.

## Usage

``` r
sev_bitwise_extract(value, fromBit, toBit = NULL)
```

## Arguments

- value:

  A numeric value from which bits are to be extracted.

- fromBit:

  The starting bit position from which extraction should begin.

- toBit:

  (optional) The ending bit position at which extraction should stop. If
  not provided, extraction will be performed for a single bit at the
  `fromBit` position.

## Value

A numeric value representing the extracted bits.

## Details

The function performs bitwise right shift and bitwise AND operations to
extract the desired bits from the input value. If only `fromBit` is
provided, a single bit is extracted. If both `fromBit` and `toBit` are
provided, a range of bits is extracted, inclusive of both positions. The
extracted bits are returned as a numeric value.

## Examples

``` r
if (FALSE) { # \dontrun{
# Bits 2 and 3 of a quality band
qa <- ee$Image("MODIS/061/MOD09A1/2024_01_01")$select("StateQA")
sev_bitwise_extract(qa, fromBit = 2, toBit = 3)
} # }
```
