/* Define the project directory. */
%let project=%sysget(HOME)/chilli-econometrics-workshop;
/* Assign libraries and file references. */

libname c_mmtc "&project/rawdata";

filename gis "&project/GIS";
filename programs "&project/programs";
filename rawdata "&project/rawdata";

run;
/*
proc import 
		datafile="&project/rawdata/DRYCHILLIES1.csv" 
		out=CHL_raw dbms=CSV replace;
	DATAROW=3;
	getnames=yes;
run;
*/

data drychillies;
	infile "&project/rawdata/DRYCHILLIES1.csv" dsd 
		dlm=',' firstobs=2 truncover;
input market :$40.
      date :?? anydtdte.
      variety :$30.
      grade :$20.
      arrival :?? best32.
      unit :$20.
      minp :?? best32.
      maxp :?? best32.
      modal :?? best32.
      dist :$30.;
      
format date date9.;
run;
data clim; set c_mmtc.climvars;
run;


PROC CONTENTS DATA=drychillies;
RUN;      
proc contents data=clim;
run;


/*****************************************************************
 PROGRAM  : 01_SQL_Data_Investigation.sas
 PURPOSE  : Explore and understand the dry chillies dataset
 DATA     : Krishi Marata Vahini, Karnataka
 LECTURE  : Regression: An Example
*****************************************************************/

/*---------------------------------------------------------------
 STEP 1.1: Overall profile of the dataset

 COUNT(*)          : Counts all observations
 COUNT(DISTINCT x) : Counts unique nonmissing values of x
 MIN(date)         : Earliest date in the dataset
 MAX(date)         : Latest date in the dataset
 AS                : Assigns a name to the resulting column
---------------------------------------------------------------*/

proc sql;

    title "Overall Profile of Dry Chillies Dataset";

    select count(*)                as NObs,
           count(distinct market)  as NMarkets,
           count(distinct dist)    as NDistricts,
           count(distinct variety) as NVarieties,
           count(distinct grade)   as NGrades,
           min(date) as StartDate format=date9.,
           max(date) as EndDate   format=date9.

    from drychillies;

quit;

title;


/*---------------------------------------------------------------
 STEP 1.2: Identify exact duplicate records

 Two records are considered exact duplicates when all
 ten variables have identical values.

 GROUP BY : Groups observations with identical values
 HAVING   : Filters groups after aggregation
 ORDER BY : Sorts the resulting observations
 DESC     : Descending order

 CREATE TABLE saves the results as a SAS dataset.
---------------------------------------------------------------*/

proc sql;

    create table duplicates as

    select market, date, variety, grade,
           arrival, unit, minp, maxp, modal, dist,
           count(*) as NObs

    from drychillies

    group by market, date, variety, grade,
             arrival, unit, minp, maxp, modal, dist

    having count(*) > 1

    order by NObs desc;

quit;


/*---------------------------------------------------------------
 STEP 1.3: Remove exact duplicate observations

 DISTINCT eliminates identical rows from the result.

 The original dataset is retained for comparison.
 A new dataset, DRYCHILLIES_UNIQUE, is created.

 IMPORTANT:
 Ideally, market names should be downfilled and other
 identifying variables standardised before deduplication.
---------------------------------------------------------------*/

proc sql;

    create table drychillies_unique as

    select distinct *

    from drychillies;

quit;



/*---------------------------------------------------------------
 Extended market profile

 COUNT(DISTINCT date) gives the number of unique
 reporting dates, rather than the number of records.

 MEAN and STD calculate the arithmetic mean and
 standard deviation of modal prices.

 Grouping by market and district avoids combining
 markets with identical names in different districts.
---------------------------------------------------------------*/

proc sql;

    title "Detailed Market Profile";

    create table market_profile as

    select market,
           dist,
           count(*) as NObs,
           count(distinct date) as TradingDays,
           count(distinct variety) as NVarieties,
           count(distinct grade) as NGrades,

           min(date) as StartDate format=date9.,
           max(date) as EndDate format=date9.,

           mean(modal) as MeanPrice format=comma12.2,
           std(modal) as StdPrice format=comma12.2

    from drychillies_unique

    group by market, dist

    order by NObs desc;

quit;

proc print data=market_profile;
run;

title;
proc sort data=drychillies;
by market date;
run;


proc means data=drychillies n nmiss min max mean;
class market;
run;
quit;

data dc; set drychillies_unique;
if date=. then delete;
if upcase(strip(market)) not in ("TOTAL", "NO RECORDS FOUND", "MARKET TOTAL");
    length DistCode 8;

    /* Standardise district names for comparison */

    length district $30;
    district = upcase(strip(dist));

    /* Assign district codes */

    if      district = "BAGALAKOT"        then DistCode=1010;
    else if district = "BALLARI"          then DistCode=73;
    else if district = "BELAGAVI"         then DistCode=75;
    else if district = "BENGALURU RURAL"  then DistCode=549;
    else if district = "BENGALURU URBAN•" then DistCode=550;
    else if district = "BENGALURU URBAN"  then DistCode=550;
    else if district = "BIDAR"            then DistCode=77;
    else if district = "CHAMARAJANAGAR"   then DistCode=1011;
    else if district = "CHICKBALLAPUR"    then DistCode=2005;
    else if district = "CHIKKAMAGALURU"   then DistCode=71;
    else if district = "CHITRADURGA"      then DistCode=72;
    else if district = "DAKSHINA KANNADA" then DistCode=80;
    else if district = "DAVANAGERE"       then DistCode=1012;
    else if district = "DHARWAD"          then DistCode=74;
    else if district = "GADAG"            then DistCode=1013;
    else if district = "HASSAN"           then DistCode=69;
    else if district = "HAVERI"           then DistCode=1014;
    else if district = "KALABURAGI"       then DistCode=79;
    else if district = "KODAGU"           then DistCode=82;
    else if district = "KOLAR"            then DistCode=65;
    else if district = "KOPPAL"           then DistCode=1015;
    else if district = "MANDYA"           then DistCode=68;
    else if district = "MYSURU"           then DistCode=67;
    else if district = "RAICHUR"          then DistCode=78;
    else if district = "RAMNAGAR"         then DistCode=2004;
    else if district = "SHIVAMOGGA"       then DistCode=70;
    else if district = "TUMAKURU"         then DistCode=66;
    else if district = "UDUPI"            then DistCode=1016;
    else if district = "UTTARA KANNADA"   then DistCode=81;
    else if district = "VIJAYAPURA"       then DistCode=76;
    else if district = "YADGIR"           then DistCode=2025;

    /* Vijayanagara: historical Ballari district */

    else if district = "VIJAYANAGARA"    then DistCode=73;

    /* Assign missing value to unidentified districts */

    else DistCode=.;

    label DistCode = "District Code";

    /* Drop the temporary variable */

    drop district;

run;

proc means data=dc n nmiss min max mean;
class DistCode;
run;
quit;

/*****************************************************************
*****************************************************************
*****************************************************************
*****************************************************************
 PROGRAM  : 02_SQL_Data_Integration.sas
 PURPOSE  : Merge dry chillies and climate datasets
 METHOD   : SQL JOIN
 KEY      : District and Year
 LECTURE  : Regression: An Example
*****************************************************************/

/*---------------------------------------------------------------
 STEP 2.1: Understand the climate dataset

 Before merging two datasets, investigate their
 geographical and temporal coverage.

 The climate dataset contains annual observations
 identified by district and year.
---------------------------------------------------------------*/

proc sql;

    title "District-wise Coverage of Climate Data";

    select DistCode,
           DistName,
           count(*) as NObs,
           min(Year) as StartYear,
           max(Year) as EndYear
    from clim

    group by DistCode, DistName

    order by DistName;

quit;

title;


/*---------------------------------------------------------------
 Merge dry chillies and climate datasets

 DC   : Daily market-level observations
 CLIM : Annual district-level climate observations

 Common keys:
     Spatial  : DistCode
     Temporal : Year

 A and B are aliases for the two datasets.

 A.* selects all variables from DC.

 YEAR(A.date) extracts the year from the SAS date.

 LEFT JOIN retains all observations from DC.
 Unmatched climate variables are assigned missing values.

 This is a many-to-one join.
---------------------------------------------------------------*/

proc sql;

    create table c_mmtc.dc_clim as

    select a.*,

           /* Extract year from market date */

           year(a.date) as Year,

           /* Climate variables */

           b.Year as ClimateYear,
           b.Evapo_Act,
           b.Evapo_Pot,
           b.Ave_Temp,
           b.Min_Temp,
           b.Max_Temp,
           b.Precipitation,
           b.WD,
           b.CCO,
           b.VP,
           b.WDF,
           b.DTR,
           b.GFF,
           b.Wspeed,
           b.SurfRunoff

    from dc as a

    left join clim as b

        on a.DistCode = b.DistCode

       and year(a.date) = b.Year

       and not missing(a.DistCode)

       and not missing(a.date)

    order by a.DistCode, a.market, a.date;

quit;

