# Pad a Number with Leading Zeros

This function pads a number with leading zeros to a specified width.

## Usage

``` r
sev_pad_number(x, width = 3)
```

## Arguments

- x:

  A numeric or character value to be padded.

- width:

  An integer specifying the desired width of the padded number. Default
  is 3.

## Value

A character string representing the padded number.

## Examples

``` r
sev_pad_number(7, width = 5)
#> [1] "00007"
sev_pad_number(123, width = 8)
#> [1] "00000123"
sev_pad_number("42", width = 4)
#> [1] "0042"
```
