#!/bin/zsh
# 금융투자협회가 GitHub(해외) 서버 접속을 막아서, 협회 자료는 이 Mac에서 받아 올린다.
# 올리면 GitHub Actions(push)가 페이지를 배포한다. launchd가 평일 정해진 시각에 실행.
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
cd "$(dirname "$0")" || exit 1
echo "=== $(date '+%F %T')"
git pull -q --rebase || exit 1
python3 fetch_kofia.py | tail -6
python3 -c 'import json,sys; sys.exit(1 if json.load(open("data/kofia.json")).get("failed") else 0)' || { echo "협회 받기 실패, 다음에 다시"; git checkout -q -- docs/data; exit 0; }
python3 make_csv.py
if git diff --quiet -- docs/data/fund.csv docs/data/credit.csv docs/data/shares.csv docs/data/index.csv; then
  echo "새 데이터 없음"; git checkout -q -- docs/data; exit 0
fi
git add docs/data
git commit -qm "데이터 갱신(Mac): $(tail -1 docs/data/fund.csv | cut -d, -f1)"
git push -q && echo "올림"
