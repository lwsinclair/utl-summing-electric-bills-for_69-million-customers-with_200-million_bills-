/* Electric bill summation - core technique from
   utl-summing-electric-bills-for_69-million-customers-with_200-million_bills-
   Adapted to run at small scale (3 tables, 30 rows each).
   Original uses %array/%do_over to generate 100 tables with ~2M rows each,
   then parallel SYSTASK batch jobs; the statistical logic here is identical. */

/* Step 1: Generate three small "bill tables" mimicking the 100-table design.
   Each row: customer id (id) and a bill amount (bil). */

data d1;
  do i=1 to 30;
    id = mod(i, 10) + 1;        /* 10 distinct customers */
    bil = int(1000 * ranuni(1));
    output;
  end;
  drop i;
run;quit;

data d2;
  do i=1 to 30;
    id = mod(i, 10) + 1;
    bil = int(1000 * ranuni(2));
    output;
  end;
  drop i;
run;quit;

data d3;
  do i=1 to 30;
    id = mod(i, 10) + 1;
    bil = int(1000 * ranuni(3));
    output;
  end;
  drop i;
run;quit;

/* Step 2: Intermediate summary per batch (mirrors each syssum() call).
   PROC SUMMARY with NWAY and CLASS groups by customer, sums bills. */

data batch1 / view=batch1;
  set d1 d2;
run;quit;

proc summary data=batch1 nway;
  class id;
  var bil;
  output out=want1 (drop=_type_ _freq_) sum=sumcnt;
run;quit;

data batch2 / view=batch2;
  set d3;
run;quit;

proc summary data=batch2 nway;
  class id;
  var bil;
  output out=want2 (drop=_type_ _freq_) sum=sumcnt;
run;quit;

/* Step 3: Final roll-up — view of all intermediate summaries,
   then a final PROC SUMMARY BY ID to get total bill per customer.
   This mirrors the final wantvue/proc summary step in the original. */

data wantvue / view=wantvue;
  set want1 want2;
  by id;
run;quit;

proc summary data=wantvue nway;
  by id;
  var sumcnt;
  output out=want (drop=_type_ _freq_) sum=sumbil;
run;quit;

/* Output the final per-customer totals */
proc print data=want noobs;
  title "Total Electric Bill per Customer (id, sumbil)";
run;quit;
