#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
export LC_ALL=C
for input in "${@:-data/collector/history.csv}"; do
  echo "$input"
  awk -F, 'NR==1 {split($0,name,",");next}
    NF==14 {for(i=2;i<=9;i++) if($i!="NA"){
      v=$i+0; if(!n[i]||v<lo[i])lo[i]=v; if(!n[i]||v>hi[i])hi[i]=v; n[i]++;sum[i]+=v
    }}
    END{printf "%-12s %8s %10s %10s %10s\n","metric","count","min","mean","max"
      for(i=2;i<=9;i++)if(n[i]) printf "%-12s %8d %10.3f %10.3f %10.3f\n",name[i],n[i],lo[i],sum[i]/n[i],hi[i]}' "$input"
done
