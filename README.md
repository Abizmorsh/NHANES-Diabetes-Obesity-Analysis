# NHANES Diabetes and Obesity Analysis

**Association Between Obesity and Self-Reported Diabetes Among U.S. Adults**

Moshood A. Garuba | Doctoral student in biostatistics, Georgia Southern University

## Objective

Evaluate the association between obesity and self-reported diabetes while adjusting for demographic, socioeconomic and behavioral variables using a 500-adult NHANES-derived educational sample (2009–2012).

## Study design

- Secondary cross-sectional, unweighted exploratory analysis (adults aged 21–80).
- Diabetes: self-reported yes/no; diabetes type is unspecified.
- Obesity: BMI ≥30 kg/m².
- Covariates: continuous age, gender, education, annual household income below $35,000, and physical inactivity.
- Pearson chi-square tests, available-case crude logistic regression, matched complete-case crude and adjusted logistic regression, obesity-by-age interaction, and apparent goodness-of-fit/discrimination.
- Missing BMI (3), household income (42) and education (1) were not coded as negative findings.

## Key results (from the original corrected SAS report)

| Measure | Estimate |
|---|---:|
| Participants | 500 |
| Diabetes, full sample | 57 (11.4%) |
| Diabetes among participants with obesity | 35/191 (18.32%) |
| Diabetes among participants without obesity | 21/306 (6.86%) |
| Available-case crude OR, n=497 | 3.045 (95% CI 1.713–5.412) |
| Matched complete-case crude OR, n=454 | 2.779 (95% CI 1.545–5.000) |
| Adjusted OR, n=454 | 2.928 (95% CI 1.533–5.593), p=0.0011 |
| Apparent AUC | 0.813 |
| Hosmer–Lemeshow p | 0.7244 |
| Obesity-by-age interaction Wald p | 0.5100 |

The adjusted model included 53 diabetes events. Obesity and physical inactivity were associated with greater odds of self-reported diabetes in this educational sample. The adjusted and matched crude obesity odds ratios differ by 5.36% on the OR scale; noncollapsibility precludes interpreting this difference alone as proof of confounding or its absence.

See [aggregate coefficient table](results/odds_ratios.csv) and [sample counts](results/obesity_diabetes_counts.csv).

## Reproduce the analysis

1. Obtain the educational dataset from [OpenIntro](https://openintrostat.github.io/openintro/reference/nhanes.samp.adult.500.html). The project originally used the supplied 500-row, 76-column CSV. Do not substitute an unrelated NHANES extract.
2. Save it as `data/nhanes.samp.adult.500.csv`.
3. In SAS Studio or SAS 9.4, open [analysis.sas](sas/analysis.sas), adjust the CSV path for your local environment, and execute the entire program.
4. Confirm the validation checks: 500 records, 57 diabetes cases, 497 with BMI, 454 complete cases, and 53 complete-case diabetes events.

The SAS script is adapted from the corrected course analysis; the machine-specific path is removed and literal education missing values, the matched crude model and age-category table are included. The archived aggregate estimates are from the original completed analysis, not a fresh run of this adapted script. The adapted script has not yet been executed in SAS.

An optional [base R companion script](R/replicate.R) checks the same counts, fits the three logistic models and interaction, computes apparent AUC and compares the adjusted obesity estimate with the report. It is a new implementation, pending runtime validation.

## Limitations

These findings are not causal, do not estimate national prevalence or effects, and do not distinguish diabetes type. The educational subset lacks complete survey design and weight information. Complete-case exclusion may induce selection bias; sparse categories, 53 events and lack of external validation constrain interpretation. Odds ratios are not risk ratios. AUC and Hosmer–Lemeshow describe apparent, not externally validated, performance.

Individual-level records, SAS logs and private course materials are not distributed. No redistribution license is asserted.
