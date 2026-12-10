%let project=%sysget(HOME)/chilli-econometrics-workshop;
/* Assign libraries and file references. */

libname c_mmtc "&project/rawdata";

filename gis "&project/GIS";
filename programs "&project/programs";
filename rawdata "&project/rawdata";

/* REGRESSION: AN EXAMPLE — Visualisation classroom script */
/* 01. Connect to the project library and import the district shapefile (once). */

proc mapimport datafile="&project/GIS/gadm36_IND_2.shp"
    out=work.states;
run;

/* 02. Define calendar month labels for all subsequent graphs. */
proc format;
    value monthfmt 1='Jan' 2='Feb' 3='Mar' 4='Apr' 5='May' 6='Jun'
                   7='Jul' 8='Aug' 9='Sep' 10='Oct' 11='Nov' 12='Dec';
run;

/* 03. Load the climate and market data and prepare calendar months. */
data climvars; set c_mmtc.climvars; run;
data dc_clim;
    set c_mmtc.dc_clim(rename=(modal=price arrival=qty));
    monthno=month(date);
    format monthno monthfmt.;
run;

/* 04. Inspect the imported shapefile. */
proc contents data=states; run;

/* 05. Extract Karnataka district polygons. */
data karnataka_map;
    set work.states;
    where upcase(strip(name_1))='KARNATAKA';
run;

/* 06. Create one response record per geographical district. */
proc sort data=karnataka_map out=karnataka_resp(keep=gid_2 name_2) nodupkey;
    by gid_2;
run;

/* 07. Harmonise GADM district names with climate district codes. */
data karnataka_resp;
    set karnataka_resp;
    length DistCode 8;
    if      name_2="Bagalkot"         then DistCode=1010;
    else if name_2="Bangalore"        then DistCode=550;
    else if name_2="Bangalore Rural"  then DistCode=549;
    else if name_2="Belgaum"          then DistCode=75;
    else if name_2="Bellary"          then DistCode=73;
    else if name_2="Bidar"            then DistCode=77;
    else if name_2="Bijapur"          then DistCode=76;
    else if name_2="Chamrajnagar"     then DistCode=1011;
    else if name_2="Chikballapura"    then DistCode=2005;
    else if name_2="Chikmagalur"      then DistCode=71;
    else if name_2="Chitradurga"      then DistCode=72;
    else if name_2="Dakshina Kannada" then DistCode=80;
    else if name_2="Davanagere"       then DistCode=1012;
    else if name_2="Dharwad"          then DistCode=74;
    else if name_2="Gadag"            then DistCode=1013;
    else if name_2="Gulbarga"         then DistCode=79;
    else if name_2="Hassan"           then DistCode=69;
    else if name_2="Haveri"           then DistCode=1014;
    else if name_2="Kodagu"           then DistCode=82;
    else if name_2="Kolar"            then DistCode=65;
    else if name_2="Koppal"           then DistCode=1015;
    else if name_2="Mandya"           then DistCode=68;
    else if name_2="Mysore"           then DistCode=67;
    else if name_2="Raichur"          then DistCode=78;
    else if name_2="Ramanagara"       then DistCode=2004;
    else if name_2="Shimoga"          then DistCode=70;
    else if name_2="Tumkur"           then DistCode=66;
    else if name_2="Udupi"            then DistCode=1016;
    else if name_2="Uttara Kannada"   then DistCode=81;
    else if name_2="Yadgir"           then DistCode=2025;
    else DistCode=.;
    label DistCode="District Code";
run;

/* 08. Join maximum temperature to the map identifiers and draw a basic choropleth. */
%let mapyear=2023;
proc sql;
    create table climate_map as
    select a.*, b.Max_Temp
    from karnataka_resp as a
    left join c_mmtc.climvars as b
        on a.DistCode=b.DistCode
       and b.Year=&mapyear
       and not missing(a.DistCode);
quit;
ods graphics on / width=800px height=800px;
proc sgmap
    mapdata=karnataka_map
    maprespdata=climate_map;
    choromap Max_Temp /
        mapid=gid_2
          colormodel=(CX313695
                    CX74ADD1
                    CXFFFFBF
                    CXF46D43
                    CXA50026)
        lineattrs=( thickness=0.5);
    title "Spatial Distribution of Maximum Temperature";
    title2 "Karnataka - &mapyear";
run;
title;

/* Standard colour palettes */
%let TEMP = CX313695 CX74ADD1 CXFFFFBF CXF46D43 CXA50026;
%let RAIN = CXFFFFCC CXA1DAB4 CX41B6C4 CX2C7FB8 CX253494;
%let DEFICIT = CXFFFFCC CXFED976 CXFD8D3C CXE31A1C CX800026;
%let PRICE = CXF7FCF5 CXC7E9C0 CX74C476 CX238B45 CX00441B;
%let QTY = CXFCFBFD CXDADAEB CX9E9AC8 CX756BB1 CX3F007D;

/* 09. Define a reusable choropleth macro with district-year uniqueness checks. */
%macro choropleth(
    data=climvars,
    var=Max_Temp,
    year=2023,
    heading=Maximum Temperature,
    legend=Maximum Temperature,
    palette=&TEMP,
    width=750,
    height=800
    );
    %local nduplicates nvalid;
    /* Step 1: Check uniqueness of district-year keys */
    proc sql noprint;
        select count(*) into :nduplicates trimmed
        from
        (
            select DistCode
            from &data
            where Year=&year
              and not missing(DistCode)
            group by DistCode
            having count(*) > 1
        ) as duplicates;
    quit;
    /* Stop if multiple observations exist per district */
    %if &nduplicates > 0 %then %do;
        %put ERROR: Multiple observations per district.;
        %put ERROR: Aggregate &data before mapping.;
        %return;
    %end;
    /* Step 2: Merge response data with map identifiers */
    proc sql;
        create table map_response as
        select a.gid_2,
               a.name_2,
               a.DistCode,
               b.&var
        from karnataka_resp as a
        left join &data as b
            on a.DistCode=b.DistCode
           and b.Year=&year
           and not missing(a.DistCode);
    quit;
    /* Step 3: Check availability of response values */
    proc sql noprint;
        select count(&var)
            into :nvalid trimmed
        from map_response;
    quit;
    %put NOTE: &nvalid districts have valid response values.;
    /* Stop if all response values are missing */
    %if &nvalid = 0 %then %do;
        %put ERROR: No valid values for &var in &year..;
        %return;
    %end;
    /* Step 4: Assign a descriptive variable label */
    data map_response;
        set map_response;
        label &var="&legend";
    run;
    /* Step 5: Generate choropleth */
    ods graphics on /
        width=&width.px
        height=&height.px;
    proc sgmap
        mapdata=karnataka_map
        maprespdata=map_response;
        choromap &var /
            mapid=gid_2
            colormodel=(&palette)
            lineattrs=(color=black thickness=0.5);
        title "&heading";
        title2 "Karnataka - &year";
        footnote "Districts with available data: &nvalid";
    run;
    title;
    footnote;
%mend choropleth;

/* 10. Prepare annual, monthly, statewide and seasonal summaries in one SQL session. */
proc sql;
    /* Aggregate annual district prices, arrivals and price dispersion. */
    create table district_annual as
    select DistCode,
           Year,
           mean(price) as AvgPrice,
           sum(qty) as TotalQty,
           std(price) as StdPrice,
           case
               when mean(price)>0
               then 100*std(price)/mean(price)
               else .
           end as CVPrice,
           count(distinct market) as NMarkets,
           count(distinct variety) as NVarieties,
           count(*) as NObs
    from dc_clim
    where not missing(DistCode)
      and not missing(Year)
    group by DistCode, Year
    order by DistCode, Year;

    /* Aggregate monthly district prices and arrivals. */
    create table dc_monthly as
    select dist,
           intnx('month',date,0) as month format=monyy7.,
           mean(price) as avgprice,
           sum(qty) as totalqty
    from dc_clim
    where not missing(date)
      and not missing(dist)
    group by dist, calculated month
    order by dist, month;

    /* Calculate equal-district-weighted statewide monthly prices and total arrivals. */
    create table dc_state as
    select month,
           month(month) as monthno,
           mean(avgprice) as avgprice,
           sum(totalqty) as totalqty,
           count(avgprice) as NDistricts
    from dc_monthly
    group by month
    order by month;

    /* Average each calendar month across years to examine seasonality. */
    create table dc_seasonal as
    select monthno format=monthfmt.,
           mean(avgprice) as seasonal_price,
           mean(totalqty) as seasonal_qty,
           count(*) as NPeriods
    from dc_state
    group by monthno
    order by monthno;

quit;

/* 11. Map maximum temperature. */
%choropleth(
    data=climvars,
    var=Max_Temp,
    year=2023,
    heading=Spatial Distribution of Maximum Temperature,
    legend=Maximum Temperature (°C),
    palette=&TEMP
);

/* 12. Map average temperature. */
%choropleth(
    var=Ave_Temp,
    year=2023,
    heading=Spatial Distribution of Average Temperature,
    legend=Average Temperature (°C),
    palette=&TEMP
);

/* 13. Map annual precipitation. */
%choropleth(
    var=Precipitation,
    year=2023,
    heading=Spatial Distribution of Rainfall,
    legend=Annual Precipitation (mm),
    palette=&RAIN
);

/* 14. Map average chilli prices. */
%choropleth(
    data=district_annual,
    var=AvgPrice,
    year=2024,
    heading=Spatial Distribution of Chilli Prices,
    legend=Average Chilli Price,
    palette=&PRICE
);

/* 15. Map annual market arrivals. */
%choropleth(
    data=district_annual,
    var=TotalQty,
    year=2023,
    heading=Spatial Distribution of Chilli Arrivals,
    legend=Total Annual Arrivals,
    palette=&QTY
);

/* 16. Map pooled price dispersion using the coefficient of variation. */
%choropleth(
    data=district_annual,
    var=CVPrice,
    year=2023,
    heading=Spatial Distribution of Price Dispersion,
    legend=Coefficient of Variation (%),
    palette=&DEFICIT
);

/* 17. Compare district price trends in panels. */
ods graphics / width=1000px height=800px;
proc sgpanel data=dc_monthly;
    panelby dist / columns=4 rows=4 novarname;
    series x=month y=avgprice / lineattrs=(color=blue thickness=1.5);
    colaxis label="Month";
    rowaxis label="Average Price" grid;
    title "District-wise Monthly Chilli Price Trends";
run;

/* 18. Focus on six selected districts from January 2023. */
proc sgpanel data=dc_monthly;
    where dist in ("Haveri", "Dharwad", "Gadag", "Raichur", "Ballari", "Mysuru")
      and month >= '01JAN2023'd;
    panelby dist / columns=3 rows=2 novarname;
    series x=month y=avgprice / lineattrs=(color=blue thickness=2);
    colaxis label="Month";
    rowaxis label="Average Price" grid;
    title "Chilli Price Trends in Selected Districts";
run;

/* 19. Demonstrate observed prices, linear regression and LOESS in one graph. */
ods graphics / width=750px height=450px;
proc sgplot data=dc_state;
    series x=month y=avgprice / legendlabel="Observed Price"
        lineattrs=(color=gray thickness=1.5);
    reg x=month y=avgprice / nomarkers legendlabel="Linear Trend"
        lineattrs=(color=blue thickness=2 pattern=shortdash);
    loess x=month y=avgprice / nomarkers smooth=0.15
        legendlabel="Smoothed Trend" lineattrs=(color=red thickness=3);
    xaxis label="Month";
    yaxis label="Average Price" grid;
    title "Observed Chilli Prices and Fitted Time Trends";
run;

/* 20. Compare seasonal arrivals and prices using two vertical axes. */
proc sgplot data=dc_seasonal;
    vbarparm category=monthno response=seasonal_qty /
        fillattrs=(color=CX74C476)
        transparency=0.25
        legendlabel="Arrivals";
    series x=monthno y=seasonal_price /
        y2axis
        markers
        lineattrs=(color=CXA50026 thickness=3)
        markerattrs=(symbol=circlefilled size=8)
        legendlabel="Price";
    xaxis type=discrete
          discreteorder=data
          label="Calendar Month";
    yaxis label="Average Monthly Arrivals" grid;
    y2axis label="Average Chilli Price";
    keylegend / location=outside position=bottom;
    title "Seasonal Behaviour of Chilli Prices and Arrivals";
run;
title;

/* 21. Demonstrate an overall box plot; use CATEGORY=VARIETY for group comparisons. */
ods graphics / width=900px height=500px;
proc sgplot data=dc_clim;
    /* vbox price; */
    vbox price / category=variety fillattrs=(color=CX74ADD1);
    xaxis label="Chilli Variety";
    yaxis label="Chilli Price" grid;
    title "Distribution of Chilli Prices across Varieties";
run;

/* 22. Compare seasonal price distributions within each variety. */
ods graphics / width=1200px height=900px;
proc sgpanel data=dc_clim;
    panelby variety / columns=3 rows=3 novarname;
    vbox price / category=monthno
                 fillattrs=(color=CX74ADD1);
    colaxis label="Calendar Month";
    rowaxis label="Chilli Price" grid;
    title "Seasonal Distribution of Prices across Varieties";
run;
title;
