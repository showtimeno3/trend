#!/data/data/com.termux/files/usr/bin/bash
# 매일 08:17 KST에 showtimeno3/trend 의 daily 워크플로를 실행 요청한다.
# GitHub 예약 실행이 몇 시간씩 늦어서 폰이 정시에 대신 깨운다. 토큰은 ~/trend-trigger/.env (GH_TOKEN=...).
DIR=~/trend-trigger
LOG=$DIR/trigger.log
AT="08:17"
URL=https://api.github.com/repos/showtimeno3/trend/actions/workflows/daily.yml/dispatches

dispatch() {
  [ -f "$DIR/.env" ] && . "$DIR/.env"
  if [ -z "$GH_TOKEN" ]; then echo "$(date '+%F %T') 토큰 없음: $DIR/.env" >> "$LOG"; return 2; fi
  curl -s -o /dev/null -w '%{http_code}' --max-time 30 -X POST \
    -H "Authorization: Bearer $GH_TOKEN" -H "Accept: application/vnd.github+json" \
    "$URL" -d '{"ref":"main"}'
}

echo "$(date '+%F %T') 시작 (매일 $AT)" >> "$LOG"
while true; do
  now=$(date +%s)
  target=$(date -d "today $AT" +%s)
  [ "$target" -le "$now" ] && target=$(date -d "tomorrow $AT" +%s)
  sleep $((target - now))
  # 네트워크가 끊겨 있으면 5분 간격으로 최대 1시간 재시도
  for i in $(seq 1 12); do
    code=$(dispatch)
    echo "$(date '+%F %T') 시도 $i: HTTP ${code:-실패}" >> "$LOG"
    case "$code" in
      204) break ;;                     # 성공
      401|403|404|422) break ;;         # 토큰·권한 문제는 재시도해도 같음
    esac
    sleep 300
  done
done
