# Columns: epoch, status, metric, old mean, new mean, estimate, limit, samples, span.
# The caller supplies the latest ten minutes and ignores samples before a gap.
BEGIN { FS=OFS=","; first=1; key[1]="CPU"; key[2]="RAM"; key[3]="Disk_free"
        limit[1]=cpu; limit[2]=ram; limit[3]=disk }
NF==14 && $1 ~ /^[0-9]+$/ {
  if(n && ($1-t[n]>gap || $1<=t[n])) first=n+1
  t[++n]=$1
  for(j=1;j<=3;j++) v[n,j]=$(j+1)
}
END {
  if(!n) exit
  span=t[n]-t[first]; count=n-first+1
  if(count<8 || span<60){print t[n],"Learning","None",0,0,0,0,count,span; exit}
  for(i=first;i<=n;i++){
    g=(t[i]>t[first]+span/2)
    cnt[g]++; clock[g]+=t[i]-t[first]
    for(j=1;j<=3;j++) sum[g,j]+=v[i,j]
  }
  if(cnt[0]<2 || cnt[1]<2){print t[n],"Learning","None",0,0,0,0,count,span; exit}
  elapsed=clock[1]/cnt[1]-clock[0]/cnt[0]
  for(j=1;j<=3;j++){
    old=sum[0,j]/cnt[0]; recent=sum[1,j]/cnt[1]
    slope=(recent-old)/elapsed
    p=recent+slope*(span-clock[1]/cnt[1]+1800)
    p=p<0?0:(p>100?100:p)
    # Require visible movement to suppress tiny oscillations.
    delta=(j==3?old-recent:recent-old)
    crosses=(j==3 ? (recent>=limit[j] && p<limit[j] && v[n,j]>=limit[j]) : (recent<limit[j] && p>=limit[j] && v[n,j]<limit[j]))
    risk=(crosses && delta>=(j==3?0.05:0.5))
    if(j==1 || risk){
      result=sprintf("%d,%s,%s,%.3f,%.3f,%.3f,%.3f,%d,%d",t[n],risk?"Risk":"Stable",key[j],old,recent,p,limit[j],count,span)
    }
    if(risk)break
  }
  print result
}
