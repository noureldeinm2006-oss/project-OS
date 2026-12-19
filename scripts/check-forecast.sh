#!/usr/bin/env bash
# For each forecast find the nearest reading in the next 30 min +/- one interval.
set -eu
cd "$(dirname "$0")/.."
export LC_ALL=C
tol=$(cut -d, -f2 data/collector/source.csv)
awk -F, -v tol="$tol" '
  NR==FNR {if($1~/^[0-9]+$/){x[$1,"CPU"]=$2; x[$1,"RAM"]=$3; x[$1,"Disk_free"]=$4}next}
  $2=="Stable"||$2=="Risk" {
    target=$1+1800
    for(d=0;d<=tol;d++){
      t=target+d
      if(!((t,$3) in x))t=target-d
      if((t,$3) in x){
        actual=x[t,$3]; err=$6-actual; if(err<0)err=-err
        printf "%s %s forecast %.3f%% actual %.3f%% error %.3f pp\n",$1,$3,$6,actual,err
        n++; total+=err; break
      }
    }
  }
  END{if(n)printf "Matched %d. Mean absolute error %.3f percentage points.\n",n,total/n
      else print "No matches. Keep collecting for 30 minutes after a forecast."}' data/collector/history.csv data/brain/predictions.csv
