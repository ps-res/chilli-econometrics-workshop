# Regression: An Example

**Applied econometrics workshop using SAS**  
**Resource person:** Dr. P. S. Sasidhar  
Department of Economics, Vijayanagara Sri Krishnadevaraya University, Ballari, Karnataka, India

This repository contains the SAS demonstration programs for a three-hour invited lecture for faculty and postgraduate researchers. The case study integrates dry chilli market observations and district-level climate indicators for Karnataka.

> **Data availability:** The public repository includes the SAS programs and **prepared district climate data** (`rawdata/climvars.sas7bdat`). The original market observations, merged market–climate dataset and GIS files are not included while their redistribution permissions are reviewed. The scripts will not execute end-to-end until suitable authorised market and GIS datasets are supplied. Do not interpret an absence of program errors in the author's separate environment as evidence that this public repository is independently reproducible.

## Programme

The lecture consists of two 90-minute teaching sessions, with a break between them.

| Session | Coverage |
|---|---|
| **I — Regression foundations and data preparation** | Regression motivation; assumptions, heteroskedasticity, multicollinearity and autocorrelation; software overview; SAS Studio and GitHub; CSV inspection, cleaning, district crosswalks and SQL joins. |
| **II — Visualization and estimation** | Exploratory graphs, box plots, seasonality and maps; descriptive statistics; model specifications, OLS and diagnostics; Gaussian maximum likelihood and PROC IML; interpretation and discussion. |

## Repository structure

```text
chilli-econometrics-workshop/
├── programs/
│   ├── 01_Data_preparation.sas
│   ├── 02_Data_visualization.sas
│   └── 03_Regression_analysis.sas
├── rawdata/
│   └── climvars.sas7bdat
├── .gitignore
└── README.md
```

## Using the SAS programs

1. Sign in to [SAS OnDemand for Academics](https://www.sas.com/en_us/software/on-demand-for-academics.html), or use a compatible SAS installation.
2. Download this repository as a ZIP or clone it to the SAS home directory. Keep the folder name **`chilli-econometrics-workshop`**.
3. The `rawdata/` folder already contains `climvars.sas7bdat`. Obtain an authorised copy of `DRYCHILLIES1.csv` and place it beside the climate dataset. The data preparation program creates `dc_clim.sas7bdat` there.
4. For choropleth demonstrations, create `GIS/` and place a compatible GADM v3.6 district shapefile, including its associated `.dbf`, `.shx` and `.prj` files, inside that folder. Follow the data provider's terms; GIS work is optional.
5. Open the SAS programs from `programs/` and execute the required sections in sequence. Inspect the SAS log and intermediate results after every stage.

All three scripts use:

```sas
%let project=%sysget(HOME)/chilli-econometrics-workshop;
libname c_mmtc "&project/rawdata";
filename gis "&project/GIS";
filename programs "&project/programs";
filename rawdata "&project/rawdata";
```

**Run order:** [1. Data preparation](programs/01_Data_preparation.sas) → [2. Data visualization](programs/02_Data_visualization.sas) → [3. Regression analysis](programs/03_Regression_analysis.sas).

The visualization and regression scripts expect the merged market–climate data produced by the preparation script. Some procedures (including PROC MODEL, PROC IML and geospatial procedures) require SAS products or features that may not be available in every installation.

## Suggested classroom activities

- Identify invalid records, duplicate market observations and missing data.
- Explain why a **LEFT JOIN** retains market rows even without matching climate records, and check the uniqueness of district–year climate keys.
- Compare conditional means, price distributions and market-season patterns.
- Interpret logarithmic regressions and categorical indicators.
- Diagnose multicollinearity and discuss the appropriate treatment of dependence and heteroskedasticity.
- Compare ordinary least squares and Gaussian maximum likelihood estimates using the same observations.

## Methodological cautions

Market data may contain multiple daily records per district, while climate variables are annual. District-year climate values can consequently recur across many rows. Reporting dates may be irregular; a row lag is not necessarily a one-day lag. Market prices and arrivals can also be jointly determined, so regression coefficients should not automatically be interpreted as causal relationships. Review duplicate keys, missing matches, and model assumptions before interpreting estimates.

## Sources and use

- Market source: **Krishi Marata Vahini**, Government of Karnataka.
- Climate background: [TerraClimate](https://www.climatologylab.org/terraclimate.html).
- District boundaries: [GADM](https://gadm.org/).
- Statistical environment: [SAS OnDemand for Academics](https://www.sas.com/en_us/software/on-demand-for-academics.html).

The prepared climate data are derived from TerraClimate; the [Earth Engine TerraClimate entry](https://developers.google.com/earth-engine/datasets/catalog/IDAHO_EPSCOR_TERRACLIMATE) describes that underlying collection as CC0. Original market data and spatial boundaries remain subject to their providers' conditions. **No blanket redistribution rights or licence for third-party data are asserted.** The public scripts are supplied as educational examples; a code licence has not yet been selected.

**Maintainer:** ps-res
