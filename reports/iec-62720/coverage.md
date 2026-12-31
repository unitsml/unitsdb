# IEC 62720 (IEC CDD) mapping and conversion coverage report

Corpus: 2559 entities (/Users/mulgogi/src/opencdd/data-private/data/iec-62720/database.json).

## Mapping

| metric | count |
|---|---|
| UnitsDB units | 487 |
| Units carrying an `iec-62720` identifier | 347 |
| Units without an IEC CDD map | 140 |
| Malformed IRDIs | 0 |
| Duplicate IRDIs | 0 |
| IRDIs missing from the corpus | 0 |

## Conversion check against the CDD SI conversions

| status | count |
|---|---|
| agreed | 315 |
| cdd_rounded | 17 |
| logarithmic | 2 |
| no_cdd_conversion | 12 |
| no_unitsdb_conversion | 1 |
| dimension_mismatch | 0 |
| factor_mismatch | 0 |
| offset_mismatch | 0 |

- `agreed`: the unit's SI factor and dimension vector equal the CDD Float64ConversionFrom to within 1e-9 (relative).
- `cdd_rounded`: the unit's factor is more precise than the 6-7 significant digits CDD prints; the difference is at most 1e-5 relative.
- `logarithmic`: level units (or units composed from them); CDD carries no linear SI conversion for levels.
- `no_cdd_conversion`: the CDD record has no SI Float64ConversionFrom (logarithmic, affine-logarithmic or deprecated dose units).
- `no_unitsdb_conversion`: unitsdb carries no linear conversion for the unit (the logarithmic frequency intervals octave and decade).

### cdd_rounded (17)

- Oe → 0112/2///62720#UAB134 (oersted) — relative difference 1.94e-08
- mmHg → 0112/2///62720#UAA876 (conventional millimetre of mercury) — relative difference 3.00e-06
- Btu_th → 0112/2///62720#UAA122 (British thermal unit (thermochemical)) — relative difference 2.51e-07
- Lambert → 0112/2///62720#UAB259 (lambert) — relative difference 4.34e-08
- Gi → 0112/2///62720#UAB211 (gilbert) — relative difference 1.94e-08
- cwt (US) → 0112/2///62720#UAA406 (hundred pound (cwt) / hundred weight (US)) — relative difference 6.61e-08
- oz_troy → 0112/2///62720#UAB082 (troy ounce) — relative difference 1.03e-07
- lb_troy → 0112/2///62720#UAB197 (troy pound (US)) — relative difference 1.03e-07
- dwt (troy) → 0112/2///62720#UAB182 (pennyweight) — relative difference 1.03e-07
- dr → 0112/2///62720#UAB181 (dram (UK)) — relative difference 1.03e-07
- pdl → 0112/2///62720#UAB233 (poundal) — relative difference 3.30e-07
- statcoulomb → 0112/2///62720#UAB212 (franklin) — relative difference 1.44e-08
- hp → 0112/2///62720#UAA536 (horsepower (brake)) — relative difference 1.72e-07
- Btu → 0112/2///62720#UAA114 (British thermal unit (international table)) — relative difference 1.40e-07
- a_tropical_year → 0112/2///62720#UAB029 (tropical year) — relative difference 1.24e-07
- a_sidereal_year → 0112/2///62720#UAB028 (sidereal year) — relative difference 1.57e-08
- den → 0112/2///62720#UAB244 (denier) — relative difference 1.00e-07

### logarithmic (2)

- Np → 0112/2///62720#UAA253 (neper)
- Np*s^-1 → 0112/2///62720#UAA254 (neper per second)

### no_cdd_conversion (12)

- rem → 0112/2///62720#UAA971 (roentgen equivalent)
- bel_B → 0112/2///62720#UAB351 (bel)
- dB → 0112/2///62720#UAA409 (decibel)
- pH → 0112/2///62720#UAD972 (pH (potential of hydrogen))
- dBm → 0112/2///62720#UAD891 (decibel milliwatt)
- oct → 0112/2///62720#UAA914 (octave)
- phon → 0112/2///62720#UAA937 (phon)
- sone → 0112/2///62720#UAA985 (sone)
- rad_radiation → 0112/2///62720#UAD974 (radiation)
- dBW → 0112/2///62720#UAD924 (decibel watt)
- dBV → 0112/2///62720#UAE001 (decibel volt)
- dBuV → 0112/2///62720#UAE157 (decibel microvolt)

### no_unitsdb_conversion (1)

- dec → 0112/2///62720#UAB338 (decade)
