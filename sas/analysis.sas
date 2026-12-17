/*=======================================================================
 BIOS 6531 COURSE RESEARCH PROJECT
 Association Between Obesity and Self-Reported Diabetes
 500-adult NHANES educational sample (2009-2012)

 IMPORTANT:
 1. Upload nhanes.samp.adult.500.csv to SAS Studio.
 2. Change ONLY the %LET CSVFILE path below if your folder differs.
 3. Run the ENTIRE PROGRAM from the top, not individual later sections.
 4. This is an UNWEIGHTED SUBSAMPLE analysis, NOT a national estimate.
=======================================================================*/

options nodate nonumber;

/* STEP 1. IMPORT THE ACTUAL CSV FILE (not this .sas program) */
%let csvfile=data/nhanes.samp.adult.500.csv;

filename nhfile "&csvfile";
%put NOTE: CSV path = &csvfile;
%put NOTE: CSV exists (1=yes, 0=no) = %sysfunc(fexist(nhfile));

proc import datafile="&csvfile"
    out=work.nhanes_raw
    dbms=csv
    replace;
    guessingrows=max;
    getnames=yes;
run;

/* Inspect variable names/types and first rows. */
proc contents data=work.nhanes_raw varnum;
run;
/* Participant-level printing intentionally omitted. */

/* STEP 2. REPAIR VARIABLE TYPES AND CREATE ANALYSIS VARIABLES.
   PROC IMPORT occasionally treats BMI as CHARACTER when blank/non-numeric
   entries are present. VVALUE() works whether the original is character
   or numeric. RENAME= allows us to create a new numeric BMI safely.
   The same safeguard is applied to HHIncomeMid and Age. */

data work.analysis;
    set work.nhanes_raw(rename=(BMI=BMI_import
                                HHIncomeMid=IncomeMid_import
                                Age=Age_import));

    BMI = input(strip(vvalue(BMI_import)), ?? best32.);
    HHIncomeMid = input(strip(vvalue(IncomeMid_import)), ?? best32.);
    Age = input(strip(vvalue(Age_import)), ?? best32.);

    length diabetes_bin obesity inactive income_low 8;

    /* Binary outcome: Yes=1; No=0; any missing/other response=missing */
    select (upcase(strip(Diabetes)));
        when ('YES') diabetes_bin=1;
        when ('NO')  diabetes_bin=0;
        otherwise    diabetes_bin=.;
    end;

    /* Primary exposure: BMI>=30 obese; BMI<30 non-obese */
    if missing(BMI) then obesity=.;
    else obesity=(BMI >= 30);

    /* No leisure-time physical activity -> inactive=1 */
    select (upcase(strip(PhysActive)));
        when ('NO')  inactive=1;
        when ('YES') inactive=0;
        otherwise    inactive=.;
    end;

    /* Household annual income less than $35,000 */
    if missing(HHIncomeMid) then income_low=.;
    else income_low=(HHIncomeMid < 35000);

    /* Treat literal missing-value codes as missing, not education levels. */
    if upcase(strip(Education)) in ('NA','N/A','.') then call missing(Education);
    if upcase(strip(Gender)) in ('NA','N/A','.') then call missing(Gender);
    length age_group $5;
    if not missing(Age) then do;
        if Age < 45 then age_group='21-44';
        else if Age < 65 then age_group='45-64';
        else age_group='65+';
    end;

    /* Consistent complete-case sample for the adjusted and interaction models */
    complete_case = (nmiss(diabetes_bin,obesity,Age,inactive,income_low)=0
                  and not missing(Gender)
                  and not missing(Education));

    label diabetes_bin = 'Self-reported diabetes: Yes=1, No=0'
          obesity      = 'Obesity: BMI >= 30 (1=Yes)'
          inactive     = 'No physical activity (1=Inactive)'
          income_low   = 'Annual household income < $35,000'
          complete_case= 'Complete data for adjusted regression';
    drop BMI_import IncomeMid_import Age_import;
run;

/* STEP 3. VALIDATION. Expected: 500 rows, 57 diabetes=1,
   497 nonmissing BMI, 454 regression complete cases. */
proc contents data=work.analysis varnum;
run;
proc freq data=work.analysis;
    tables diabetes_bin obesity inactive income_low Gender Education
           complete_case / missing;
    title 'Data validation: frequencies and missing values';
run;
proc means data=work.analysis n nmiss mean std min max maxdec=2;
    var Age BMI HHIncomeMid;
    title 'Data validation: continuous variables';
run;

/* STEP 4. TABLE 1 - SAMPLE CHARACTERISTICS */
proc freq data=work.analysis;
    tables diabetes_bin obesity Gender Education income_low inactive / missing;
    title 'Table 1: sample characteristics (unweighted)';
run;
proc means data=work.analysis n nmiss mean std min max maxdec=2;
    var Age BMI;
    title 'Table 1: age and BMI summary';
run;

/* STEP 5. TABLE 2 - BIVARIATE ANALYSES.
   Within outcome group percentages are useful for the class report.
   CHISQ supplies Pearson chi-square and significance. */
proc freq data=work.analysis;
    where not missing(diabetes_bin) and not missing(obesity);
    tables obesity*diabetes_bin / chisq relrisk expected;
    title 'Table 2A: obesity by diabetes, Pearson chi-square and crude OR';
run;
proc freq data=work.analysis;
    tables Gender*diabetes_bin
           age_group*diabetes_bin
           Education*diabetes_bin
           income_low*diabetes_bin
           inactive*diabetes_bin / chisq;
    title 'Table 2B: categorical covariates versus diabetes';
run;

/* STEP 6. CRUDE LOGISTIC REGRESSION (all records with obesity and outcome).
   EVENT=1 ensures odds ratios refer to DIABETES = YES. */
proc logistic data=work.analysis;
    model diabetes_bin(event='1') = obesity / clodds=wald;
    oddsratio obesity;
    title 'Crude model: diabetes versus obesity';
run;

/* Crude model restricted to the identical adjusted-model sample. */
proc logistic data=work.analysis;
    where complete_case=1;
    model diabetes_bin(event='1') = obesity / clodds=wald;
    title 'Matched crude model: complete cases';
run;

/* STEP 7. ADJUSTED LOGISTIC REGRESSION.
   CLASS reference categories match the prior report specification.
   Complete-case restriction is shared with the interaction model. */
ods output ParameterEstimates=work.adjusted_parameters
           OddsRatios=work.adjusted_odds_ratios
           FitStatistics=work.adjusted_fit;
proc logistic data=work.analysis;
    where complete_case=1;
    class Gender(ref='female')
          Education(ref='8th Grade') / param=ref;
    model diabetes_bin(event='1') = obesity Age Gender Education
                                    inactive income_low
          / clodds=wald lackfit;
    oddsratio obesity;
    oddsratio Age;
    oddsratio inactive;
    oddsratio income_low;
    output out=work.adjusted_predictions(keep=pred_diabetes) p=pred_diabetes;
    title 'Table 3: adjusted logistic regression';
run;
ods output close;

/* STEP 8. EFFECT MODIFICATION: OBESITY x AGE (AGE IS CONTINUOUS).
   TEST provides a 1-df Wald test. Compare -2 Log L in the two fit
   tables for a likelihood-ratio test: LR = (-2LL reduced)-(-2LL full). */
ods output ParameterEstimates=work.interaction_parameters
           FitStatistics=work.interaction_fit;
proc logistic data=work.analysis;
    where complete_case=1;
    class Gender(ref='female')
          Education(ref='8th Grade') / param=ref;
    model diabetes_bin(event='1') = obesity Age obesity*Age
                                    Gender Education inactive income_low
          / clodds=wald;
    test obesity*Age = 0;
    title 'Interaction model: obesity by age';
run;
ods output close;

proc print data=work.adjusted_fit noobs;
    title 'Reduced model fit: inspect -2 Log L';
run;
proc print data=work.interaction_fit noobs;
    title 'Interaction model fit: inspect -2 Log L';
run;

/* STEP 9. PREDICTED PROBABILITIES / OPTIONAL DIAGNOSTICS */
proc means data=work.adjusted_predictions n mean min max maxdec=4;
    var pred_diabetes;
    title 'Predicted diabetes probabilities in the adjusted model';
run;

/* OUTPUT CHECK:
   Dataset imported: 500 records and 76 raw variables.
   Diabetes=Yes: 57; nonmissing BMI: 497.
   Obesity x diabetes table among nonmissing BMI:
       Nonobese: 285 No, 21 Yes
       Obese:    156 No, 35 Yes
   Adjusted-model complete cases: 454.
   Small differences in rounding and CI types may occur across software.
   Do not make population-representative claims from this 500-row subset.
*/
title;