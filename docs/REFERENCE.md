# FocusTimer 레퍼런스 (참고 앱 기능·화면)

참고한 앱의 화면과 기능 정리. 스크린샷은 `assets/reference/`에 있음 (pubspec에 등록하지 않았으므로 앱 번들에는 포함되지 않음).

## 1. 목표 생성 — "Master a Skill"
![goal_create](../assets/reference/goal_create.png)

| 필드 | 내용 |
|---|---|
| Name | 목표 이름 (예: 회계사) |
| Start Date | 날짜+시간, 기본값 = 지금 |
| End Date | 선택 (Optional) |
| Goal | 목표 시간(시간 단위), 기본값 10000 |
| Color | 목표 테마 색 |
| Icon | 목표 아이콘 (기본: 체크) |
| Start 버튼 | 목표 생성 |

## 2. 목표 상세
![goal_detail](../assets/reference/goal_detail.png)

- 상단: 뒤로가기, 목표 이름, ⋮ 메뉴 (수정/삭제)
- 카드
  - 아이콘 (목표 색으로 표시)
  - 타이머 `HH:MM:SS`
  - Left: 남은 시간 (hours), Goal: 목표 시간 (hours)
  - 진행률 바 + 퍼센트 (소수점 2자리, 예: `0.00%`)
  - **Add Time**: 시간을 직접 입력해서 추가
  - **Start Timer**: 스톱워치 시작
- History
  - 최신순 목록. 항목마다 날짜·시간 + 설명 + ⋮ 메뉴
  - 목표를 만들면 시작일에 "The Pathway Begins." 항목이 생김
  - **Add Note**: 메모 추가

## 이 앱에서 다르게 하는 점
- **과목 계층 추가**: 목표 > 과목 > 세션. 타이머와 Add Time은 과목을 골라서 기록하고, 과목 시간을 모두 더한 값이 목표 누적 시간이 됨.
- **뒤집기 자동 타이머** (Android): 타이머 화면이 열려 있을 때 폰을 엎으면 시작하고, 다시 들면 정지하면서 세션을 저장함. 엎어두는 동안은 근접센서로 화면이 꺼지고(배터리 절약), 들면 다시 켜짐.
- 광고 없음.
