# 증시자금·신용공여 동향

금융투자협회 종합통계포털(FreeSIS)의 일간 통계로 만든 대시보드입니다.

- 주식 > 증시자금 > 증시자금추이
- 주식 > 신용공여현황 > 신용공여 잔고 추이, 신용거래 체결주수 추이

## 데이터 갱신 방식

금융투자협회가 GitHub(해외) 서버의 접속을 막기 때문에, 데이터는 집에 있는 Mac(맥미니 M4)에서 받아 올립니다.

1. Mac의 launchd 예약 작업(`com.kofia.dashboard`)이 평일 08:10 · 12:10 · 16:10 · 17:10 · 18:40 · 21:10(KST)에 `mac_update.sh`를 실행합니다.
2. `mac_update.sh`가 `fetch_kofia.py` → `make_csv.py`로 `docs/data/`를 만들고, 새 데이터가 있을 때만 커밋해서 올립니다.
3. `docs/`가 바뀐 커밋이 올라오면 `.github/workflows/update-data.yml`이 GitHub Pages로 배포합니다.

기록은 Mac의 `~/Library/Logs/kofia-dashboard.log`에 남습니다.

## 새 Mac으로 옮길 때

GitHub CLI로 저장소 주인 계정에 로그인(`gh auth login`)한 뒤 아래 한 줄을 실행합니다. 도구 확인, 저장소 받기, 시험 실행, 예약 작업 등록까지 합니다.

```bash
zsh -c "$(curl -fsSL https://raw.githubusercontent.com/mungmoong1004/kofia-market-funds/main/mac_setup.sh)"
```

바꾸지 않고 점검만 하려면 `zsh mac_setup.sh --dry-run`을 실행합니다. 옮긴 뒤에는 예전 Mac의 예약 작업을 꺼 주세요.

```bash
launchctl bootout gui/$(id -u)/com.kofia.dashboard
```

## 로컬에서 직접 갱신

```bash
./mac_update.sh
```

받기만 하고 올리지 않으려면 `python3 fetch_kofia.py && python3 make_csv.py`를 실행합니다.
