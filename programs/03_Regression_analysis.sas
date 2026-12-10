%let project=%sysget(HOME)/chilli-econometrics-workshop;

/* 01. Assign libraries and file references. */

libname c_mmtc "&project/rawdata";

filename gis "&project/GIS";
filename programs "&project/programs";
filename rawdata "&project/rawdata";

/*=============================================================
                  REGRESSION: AN EXAMPLE
              From Raw Data to Empirical Inference
=============================================================*/


/* 02. Define calendar month labels. */

proc format;
    value monthfmt
        1='Jan'  2='Feb'  3='Mar'
        4='Apr'  5='May'  6='Jun'
        7='Jul'  8='Aug'  9='Sep'
       10='Oct' 11='Nov' 12='Dec';
run;


/* 03. Prepare data, create dummy variables and logarithmic transformations. */

data dc_clim;
    set c_mmtc.dc_clim(rename=(modal=price arrival=qty));

    variety=upcase(strip(variety));

    monthno=month(date);
    format monthno monthfmt.;

    /* Create variety dummy variables. */

    byadgi = (variety="BYADGI");
    dabbi  = (variety="DABBI");
    gowri  = (variety="GOWRIBIDANUR");
    guntur = (variety="GUNTUR");
    hybrid = (variety="HYBRID");
    kaddi  = (variety="KADDI");
    local  = (variety="LOCAL");
    mysore = (variety="MYSORE");
    other  = (variety="OTHER");

    /* Create logarithmic transformations. */

    if price>0 then lnprice=log(price);
    else lnprice=.;

    if qty>0 then lnqty=log(qty);
    else lnqty=.;

    /* Create seasonal dummy variables. */

    jan=(monthno=1);
    feb=(monthno=2);
    mar=(monthno=3);
    apr=(monthno=4);
    may=(monthno=5);
    jun=(monthno=6);
    jul=(monthno=7);
    aug=(monthno=8);
    sep=(monthno=9);
    oct=(monthno=10);
    nov=(monthno=11);
    dec=(monthno=12);

run;


/* 04. Sort observations before generating lagged variables. */

proc sort data=dc_clim;
    by DistCode market variety grade date;
run;


/* 05. Generate observation-based lags within each market-variety-grade group. */

data dc_clim;
    set dc_clim;
    by DistCode market variety grade date;

    price1=lag(price);
    price2=lag2(price);

    if first.grade then counter=0;
    counter+1;

    if counter<=1 then price1=.;
    if counter<=2 then price2=.;

    drop counter;
run;


/* 06. Examine distinct varieties and their frequency distribution. */

proc sql;
    select variety, count(*) as NObs
    from dc_clim
    group by variety
    order by NObs desc;
quit;


/*=============================================================
                    DESCRIPTIVE STATISTICS
=============================================================*/

ods graphics on;


/* 07. Examine descriptive statistics for economic and climatic variables. */

proc means data=dc_clim n nmiss min max mean stddev cv skewness;
    var price qty lnprice lnqty min_temp max_temp precipitation;
run;


/* 08. Compare price distributions across chilli varieties. */

proc means data=dc_clim n min max mean stddev cv;
    class variety;
    var price;
run;


/* 09. Examine distributions and the effect of logarithmic transformations. */

proc univariate data=dc_clim;
    var price qty lnprice lnqty;
    histogram / normal;
    qqplot / normal(mu=est sigma=est);
run;


/* 10. Examine correlations among economic and climatic variables. */

proc corr data=dc_clim pearson spearman;
    var price qty lnprice lnqty
        min_temp max_temp precipitation;
run;


/*=============================================================
                    REGRESSION SPECIFICATION
=============================================================*/

/* 11. Define a common regression specification for all estimation methods. */

%let yvar=lnprice;

%let xvars=lnqty
           byadgi dabbi guntur kaddi local mysore hybrid
           min_temp max_temp precipitation
           jan feb mar;


/* 12. Create a common complete-case estimation sample. */

data regdata;
    set dc_clim;
    if not missing(date)
       and not missing(variety)
       and nmiss(of &yvar &xvars)=0;
run;


/* 13. Examine the size of the original and regression datasets. */

proc sql;
    select count(*) as Original_Observations
    from dc_clim;

    select count(*) as Regression_Observations
    from regdata;
quit;


/*=============================================================
                 ORDINARY LEAST SQUARES: PROC REG
=============================================================*/

/* 14. Estimate a simple linear regression model in levels. */

proc reg data=regdata;
    model price=qty;

    /* Estimate a log-log model to introduce elasticity. */

    model lnprice=lnqty;

    /* Introduce qualitative explanatory variables. */

    model lnprice=lnqty
                  byadgi dabbi guntur kaddi local mysore hybrid;

    /* Introduce climatic explanatory variables. */

    model lnprice=lnqty
                  byadgi dabbi guntur kaddi local mysore hybrid
                  min_temp max_temp precipitation;

    /* Introduce seasonal dummy variables. */

    model &yvar=&xvars / vif acov spec;

run;
quit;


/* 15. Estimate the final model and save fitted values and diagnostics. */

proc reg data=regdata outest=ols_results;

    model &yvar=&xvars / vif acov spec;

    output out=reg_diagnostics
        p=predicted
        r=residual
        student=student_res
        rstudent=rstudent_res
        h=leverage
        cookd=cooksd;

run;
quit;


/*=============================================================
                      REGRESSION DIAGNOSTICS
=============================================================*/

/* 16. Examine the distribution and normality of regression residuals. */

proc univariate data=reg_diagnostics normal;
    var residual;
    histogram / normal;
    qqplot / normal(mu=est sigma=est);
run;


/* 17. Examine heteroskedasticity using residuals against fitted values. */

proc sgplot data=reg_diagnostics;

    scatter x=predicted y=residual /
        transparency=0.6;

    refline 0 / axis=y
        lineattrs=(color=red pattern=shortdash);

    xaxis label="Predicted Log Price";
    yaxis label="Residual";

    title "Residuals versus Fitted Values";

run;


/* 18. Examine influential observations using Cook's distance. */

data reg_diagnostics;
    set reg_diagnostics;
    obsno=_n_;
run;

proc sgplot data=reg_diagnostics;

    needle x=obsno y=cooksd;

    xaxis label="Observation Number";
    yaxis label="Cook's Distance";

    title "Influential Observations";

run;

title;



/*=============================================================
                MAXIMUM LIKELIHOOD: PROC MODEL
=============================================================*/

/* 19. Estimate the same regression equation using FIML. */

proc model data=regdata;

    endogenous lnprice;

    exogenous &xvars;

    parameters b0-b14;

    lnprice = b0
            + b1*lnqty
            + b2*byadgi
            + b3*dabbi
            + b4*guntur
            + b5*kaddi
            + b6*local
            + b7*mysore
            + b8*hybrid
            + b9*min_temp
            + b10*max_temp
            + b11*precipitation
            + b12*jan
            + b13*feb
            + b14*mar;

    fit lnprice / fiml
                  maxiter=2000
                  converge=1e-8
                  outest=mle_results;

run;
quit;


/*=============================================================
              MATRIX ALGEBRA AND NUMERICAL OPTIMISATION
                          PROC IML
=============================================================*/

proc iml;

    /* 20. Read the dependent and explanatory variables into matrices. */

    use regdata;
    read all var {&xvars} into x;
    read all var {&yvar} into y;
    close regdata;


    /* 21. Introduce an intercept and examine matrix dimensions. */

    n=nrow(x);
    x=j(n,1,1)||x;
    k=ncol(x);

    print n[label="Number of Observations"]
          k[label="Number of Parameters"];


    /* 22. Construct the cross-product matrices X'X and X'Y. */

    xtx=x`*x;
    xty=x`*y;

    print xtx xty;


    /* 23. Estimate OLS coefficients using the normal equations. */

    bols=solve(xtx,xty);

    rn={"Intercept" &xvars};

    print bols[rowname=rn label="OLS Coefficients"];


    /* 24. Calculate fitted values, residuals and residual sum of squares. */

    yhat=x*bols;
    e=y-yhat;

    sse=ssq(e);
    sst=ssq(y-mean(y));
    ssr=sst-sse;

    print sse ssr sst;


    /* 25. Calculate R-square and adjusted R-square. */

    rsquare=1-sse/sst;

    adjrsquare=1-(sse/(n-k))/(sst/(n-1));

    print rsquare adjrsquare;


    /* 26. Estimate residual variance and the OLS covariance matrix. */

    var_ols=sse/(n-k);

    cov_ols=var_ols*inv(xtx);

    se_ols=sqrt(vecdiag(cov_ols));


    /* 27. Calculate OLS t-statistics and p-values. */

    t_ols=bols/se_ols;

    p_ols=2*(1-probt(abs(t_ols),n-k));

    results_ols=bols||se_ols||t_ols||p_ols;

    cn={"Estimate" "StdError" "tValue" "pValue"};

    print results_ols[rowname=rn colname=cn
                      label="Matrix-Based OLS Estimates"
                      format=12.6];


    /* 28. Calculate the overall F-statistic. */

    fstat=(ssr/(k-1))/(sse/(n-k));

    probfstat=1-probf(fstat,k-1,n-k);

    print fstat probfstat;


/*=============================================================
                NUMERICAL MAXIMUM LIKELIHOOD
=============================================================*/

    /* 29. Define the Gaussian log-likelihood function. */

    start loglik(b) global(x,y,n,k);

        beta=shape(b[1:k],k,1);

        sig2=exp(b[k+1]);

        e=y-x*beta;

        ll=-0.5*n*log(2*constant("PI"))
           -0.5*n*log(sig2)
           -ssq(e)/(2*sig2);

        return(ll);

    finish loglik;


    /* 30. Specify initial parameter values for numerical optimisation. */

    initial=bols`||log(sse/n);

    optn={1 2};

    print initial[label="Initial Parameter Values"];


    /* 31. Maximise the log-likelihood using quasi-Newton optimisation. */

    call nlpqn(rc,estimate,"loglik",initial,optn);

    print rc[label="Optimisation Return Code"];


    /* 32. Recover MLE regression coefficients and residual variance. */

    bmle=shape(estimate[1:k],k,1);

    var_mle=exp(estimate[k+1]);

    maxll=loglik(estimate);

    print var_mle maxll;


    /* 33. Calculate conventional asymptotic MLE standard errors. */

    cov_mle=var_mle*inv(xtx);

    se_mle=sqrt(vecdiag(cov_mle));


    /* 34. Calculate asymptotic z-statistics and p-values. */

    z_mle=bmle/se_mle;

    p_mle=2*(1-probnorm(abs(z_mle)));

    results_mle=bmle||se_mle||z_mle||p_mle;

    cn={"Estimate" "StdError" "zValue" "pValue"};

    print results_mle[rowname=rn colname=cn
                      label="Maximum Likelihood Estimates"
                      format=12.6];


/*=============================================================
                       NUMERICAL HESSIAN
=============================================================*/

    /* 35. Numerically calculate the gradient and Hessian. */

    call nlpfdd(ll,gradient,hessian,"loglik",estimate);

    print gradient[label="Gradient at the Optimum"];


    /* 36. Estimate the covariance matrix using the inverse negative Hessian. */

    cov_hessian=inv(-hessian);

    se_hessian=sqrt(vecdiag(cov_hessian));

    rn_full=rn||{"LogVariance"};

    print se_hessian[rowname=rn_full
                     label="Hessian-Based Standard Errors"];


/*=============================================================
                     COMPARISON OF ESTIMATORS
=============================================================*/

    /* 37. Compare analytical OLS and numerical MLE coefficients. */

    difference=bols-bmle;

    comparison=bols||bmle||difference;

    cn={"OLS" "MLE" "Difference"};

    print comparison[rowname=rn colname=cn
                     label="Comparison of OLS and MLE"
                     format=14.9];


    /* 38. Compare conventional OLS, MLE and Hessian standard errors. */

    se_comparison=se_ols||se_mle||se_hessian[1:k];

    cn={"OLS_SE" "MLE_SE" "Hessian_SE"};

    print se_comparison[rowname=rn colname=cn
                        label="Comparison of Standard Errors"
                        format=12.6];


    /* 39. Compare degrees-of-freedom corrected and ML variance estimates. */

    print var_ols[label="OLS Residual Variance"]
          var_mle[label="MLE Residual Variance"];


    /* 40. Calculate likelihood-based model selection criteria. */

    npar=k+1;

    aic=-2*maxll+2*npar;

    bic=-2*maxll+npar*log(n);

    print maxll aic bic;


    /* 41. Save the comparison of coefficient estimates as a SAS dataset. */

    Parameter=t(rn);

    OLS=bols;
    MLE=bmle;
    Difference=bols-bmle;

    OLS_SE=se_ols;
    MLE_SE=se_mle;

    create iml_results var
        {Parameter OLS MLE Difference OLS_SE MLE_SE};

    append;
    close iml_results;

quit;


/*=============================================================
                       FINAL PRESENTATION
=============================================================*/

/* 42. Display the comparison of regression estimates. */

proc print data=iml_results noobs label;

    format OLS MLE Difference OLS_SE MLE_SE 14.8;

    label Parameter="Explanatory Variable"
          OLS="OLS Estimate"
          MLE="MLE Estimate"
          Difference="Difference"
          OLS_SE="OLS Standard Error"
          MLE_SE="MLE Standard Error";

    title "Comparison of OLS and Maximum Likelihood Estimates";

run;


/* 43. Visualise the estimated regression coefficients. */

proc sgplot data=iml_results;

    where Parameter ne "Intercept";

    scatter x=OLS y=Parameter /
        markerattrs=(symbol=circlefilled color=blue size=9)
        legendlabel="OLS";

    scatter x=MLE y=Parameter /
        markerattrs=(symbol=plus color=red size=12)
        legendlabel="MLE";

    refline 0 / axis=x
        lineattrs=(color=gray pattern=shortdash);

    xaxis label="Estimated Regression Coefficient" grid;
    yaxis label="Explanatory Variable";

    title "OLS versus Maximum Likelihood Estimates";

run;

title;