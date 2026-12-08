#!/bin/zsh
# 새 Mac에서 금융투자협회 대시보드 데이터 수집을 설정한다.
#   1) 필요한 도구 확인(Xcode 명령행 도구, Homebrew, GitHub CLI)과 GitHub 로그인 확인
#   2) 저장소를 ~/claude/003_주식_증시자금추이 에 받기 (이미 있으면 최신으로 갱신)
#   3) 수집 스크립트(mac_update.sh) 시험 실행
#   4) launchd 예약 작업(평일 08:10 12:10 16:10 17:10 18:40 21:10) 등록
#
# 사용법:
#   zsh mac_setup.sh            # 설정
#   zsh mac_setup.sh --dry-run  # 아무것도 바꾸지 않고 점검만 (만들 plist 내용 출력)
#
# 저장소를 받기 전이라면 아래 한 줄로 바로 실행할 수 있다:
#   zsh -c "$(curl -fsSL https://raw.githubusercontent.com/mungmoong1004/kofia-market-funds/main/mac_setup.sh)"

set -u
DRY=0; [[ "${1:-}" == "--dry-run" ]] && DRY=1

REPO="mungmoong1004/kofia-market-funds"
DIR="$HOME/claude/003_주식_증시자금추이"
LABEL="com.kofia.dashboard"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/kofia-dashboard.log"
GIT_NAME="mungmoong1004"
GIT_EMAIL="53117361+mungmoong1004@users.noreply.github.com"
TIMES=("8 10" "12 10" "16 10" "17 10" "18 40" "21 10")   # 시 분 (평일)

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
ok()   { print -P "%F{green}✔%f $*"; }
warn() { print -P "%F{yellow}!%f $*"; }
fail() { print -P "%F{red}✘%f $*"; exit 1; }
step() { print -P "\n%B== $*%b"; }
[[ $DRY == 1 ]] && warn "점검 모드: 아무것도 설치·변경하지 않습니다."

step "1. 도구 확인"
if xcode-select -p >/dev/null 2>&1 && /usr/bin/python3 -c 'import zoneinfo' 2>/dev/null; then
  ok "Xcode 명령행 도구 (git, python3 $(/usr/bin/python3 -V 2>&1 | cut -d' ' -f2))"
else
  [[ $DRY == 1 ]] && fail "Xcode 명령행 도구가 없습니다."
  xcode-select --install 2>/dev/null
  fail "Xcode 명령행 도구 설치 창이 떴습니다. 설치를 마친 뒤 이 스크립트를 다시 실행하세요."
fi
if command -v brew >/dev/null; then ok "Homebrew"; else
  fail "Homebrew가 없습니다. https://brew.sh 의 설치 명령을 먼저 실행한 뒤 다시 실행하세요."
fi
if command -v gh >/dev/null; then ok "GitHub CLI"; else
  [[ $DRY == 1 ]] && fail "GitHub CLI(gh)가 없습니다."
  brew install gh || fail "gh 설치 실패"; ok "GitHub CLI 설치"
fi
if gh auth status >/dev/null 2>&1; then
  ok "GitHub 로그인: $(gh api user --jq .login 2>/dev/null)"
else
  fail "GitHub에 로그인되어 있지 않습니다. 터미널에서 'gh auth login' 을 먼저 실행하세요."
fi
gh api "repos/$REPO" --jq .permissions.push 2>/dev/null | grep -q true || fail "$REPO 에 올릴 권한이 없습니다. 저장소 주인 계정으로 로그인했는지 확인하세요."
if [[ $DRY == 0 ]]; then gh auth setup-git && ok "git이 GitHub 로그인을 쓰도록 설정"; fi

step "2. 저장소"
if [[ -d "$DIR/.git" ]]; then
  ok "이미 있음: $DIR"
  [[ $DRY == 0 ]] && { git -C "$DIR" pull -q --rebase && ok "최신으로 갱신" || fail "git pull 실패 (로컬 변경이 있는지 확인)"; }
else
  [[ $DRY == 1 ]] && warn "받을 위치: $DIR (아직 없음)" || {
    mkdir -p "${DIR:h}" && gh repo clone "$REPO" "$DIR" -- -q && ok "받음: $DIR" || fail "저장소 받기 실패"; }
fi
if [[ $DRY == 0 ]]; then
  git -C "$DIR" config user.name "$GIT_NAME"
  git -C "$DIR" config user.email "$GIT_EMAIL"
  chmod +x "$DIR/mac_update.sh"
  ok "커밋 작성자: $GIT_NAME (GitHub 비공개 주소)"
fi

step "3. 수집 시험 실행"
if [[ $DRY == 1 ]]; then
  code=$(curl -s -m 20 -o /dev/null -w '%{http_code}' -X POST 'https://freesis.kofia.or.kr/meta/getMetaDataList.do' \
    -H 'Content-Type: application/json' \
    -d '{"dmSearch":{"tmpV40":"1000000","tmpV41":"1","tmpV1":"D","tmpV45":"20260101","tmpV46":"20260105","OBJ_NM":"STATSCU0100000060BO"}}')
  [[ $code == 200 ]] && ok "금융투자협회 접속 가능" || warn "금융투자협회 응답: $code"
else
  mkdir -p "${LOG:h}"
  if "$DIR/mac_update.sh" 2>&1 | tee -a "$LOG" | tail -3; then ok "시험 실행 끝 (위 마지막 줄이 '새 데이터 없음' 또는 '올림'이면 정상)"
  else fail "시험 실행 실패. $LOG 를 확인하세요."; fi
fi

step "4. 예약 작업 (launchd)"
intervals=""
for wd in 1 2 3 4 5; do for t in "${TIMES[@]}"; do
  h=${t% *}; m=${t#* }
  intervals+="<dict><key>Weekday</key><integer>$wd</integer><key>Hour</key><integer>$h</integer><key>Minute</key><integer>$m</integer></dict>
"
done; done
plist_xml="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>$DIR/mac_update.sh</string></array>
<key>StandardOutPath</key><string>$LOG</string>
<key>StandardErrorPath</key><string>$LOG</string>
<key>StartCalendarInterval</key><array>
${intervals}</array></dict></plist>"
if [[ $DRY == 1 ]]; then
  print -r -- "$plist_xml" | plutil -lint - >/dev/null && ok "만들 plist 형식 정상 ($PLIST)"
  print -r -- "$plist_xml" | head -8; print "  … (평일 5일 × ${#TIMES[@]}회)"
else
  mkdir -p "${PLIST:h}"
  print -r -- "$plist_xml" > "$PLIST"
  plutil -lint "$PLIST" >/dev/null || fail "plist 형식 오류"
  launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
  launchctl bootstrap "gui/$(id -u)" "$PLIST" || fail "예약 작업 등록 실패"
  launchctl print "gui/$(id -u)/$LABEL" >/dev/null 2>&1 && ok "등록됨: $LABEL (평일 ${(j:, :)${TIMES// /:}})" || fail "등록 확인 실패"
fi

step "끝"
cat <<EOF
- 기록: $LOG
- 새 Mac이 정해진 시각에 잠자기 상태면 깨어난 뒤 한 번 실행됩니다.
  놓치지 않으려면 시스템 설정 > 에너지에서 잠자기 방지를 켜 두세요.
- 예전 Mac의 예약 작업은 꺼 주세요 (예전 Mac에서 실행):
    launchctl bootout gui/\$(id -u)/$LABEL
EOF
