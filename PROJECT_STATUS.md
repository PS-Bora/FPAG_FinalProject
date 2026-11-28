# 현재 상태 — V5 SMART MODE

## 2026-11-28 Vivado 인계

- 현재 작업 폴더는 문서 작성 전 빈 Git 작업 트리였다. 기존 상태 문서와 V5 소스 패키지는 다운로드의 Codex 인계본에서 확인했다. 로컬 Vivado 2020.2 프로젝트 Final_Project_05/Final_Project_00.xpr이 참조하는 imports/rtl의 모듈 15개가 Codex 인계본과 SHA-256 기준으로 일치했다.
- 사용자는 보드에서 게임 동작을 확인했다. 이번에는 기존 routed DCP로 보고서를 읽고 다시 추출했다. 새 RTL 시뮬레이션, 합성, Implementation 및 보드 재시험은 수행하지 않았다. 기존 VALIDATION.txt는 소스 패키지 작성 당시 기록이다.
- 개발 환경은 Zybo Z7-20, xc7z020clg400-1, Vivado 2020.2, 입력 125 MHz, 픽셀 클럭 25.17397 MHz, 640×480 RGB444, 전체 주사 800×524, 4×4 키패드와 7세그먼트다. 기존 IP·핀·포트와 Verilog-2001 강의 규칙을 유지한다. RTL과 테스트벤치에서 for, while, function, task, generate, genvar, wait 및 SystemVerilog 전용 문법은 금지다.
- 자원 기준은 LUT 7,085/53,200, FF 1,177/106,400, BRAM 0/140, DSP 0/220, I/O 36/125, BUFG 2/32, MMCM 1/4이다. 계층 집계에서 u_game은 LUT 5,564개와 FF 825개다. 합성에서 평탄화된 회로는 계층별 숫자 해석에 주의한다.
- Setup WNS −6.337 ns, TNS −5,917.371 ns, 실패 1,043/2,234. Hold WHS +0.167 ns, THS 0 ns, 실패 0/2,234.
- 최악 경로는 u_graph/u_input/previous_key_reg[0]/C → u_graph/u_game/blue_mask_reg[11][12]/CE다. 같은 픽셀 클럭에서 요구 시간 39.724 ns, 데이터 지연 45.506 ns(논리 15.674 ns, 배선 29.832 ns), 논리 64단계다. 마지막 제어 네트는 fanout 466, 지연 1.565 ns다. 키 이벤트 검출, 플레이어 다음 좌표, CPU 후보 평가·선택, 포획, player_crash 및 맵 갱신 CE가 이 경로에 연결된다.
- check_timing은 클럭 없는 레지스터와 내부 최대 지연 제약 누락을 각각 0개로 보고했다. 입력 5개·출력 30개의 지연 제약은 미지정으로 보고됐으며 인터페이스별 타이밍 의도 확인이 필요하다.
- 전력은 기존 라우팅 보고서 기준 0.260 W 추정(동적 0.152 W, 정적 0.108 W)이며 신뢰도는 Low다.
- docs/FPGA_Report에 동일 routed DCP에서 추출한 utilization, hierarchy, timing_summary, timing_paths와 기존 power 보고서를 보관했다.

## 구현된 기능

- HOME 방향키로 GENERAL 즉시 시작, A 메뉴. 메뉴 1 Crossy Road, 2/3 미정, 7 순위. 모드 1 GENERAL, 2 EASY CPU TAG, 3/4 미정, 5 SMART MODE. A 홈, B 이전/재개, C 재시작, D 일시정지. 8 앞, 0 왼쪽, F 뒤, E 오른쪽. 순위는 8/F 상하, 0/E 게임 간 이동.
- 초원/도로/통나무 강/철도/고정 나뭇잎. 주황색 64px/파란색 32px 자동차. 긴 통나무 128px/짧은 64px. 최대 도로 8행 및 통나무 강 8행, 나뭇잎/철도 한 행. 픽셀 스크롤, 시작 전 안전 지대, 카메라 추적.
- 30점 단위로 빠른 장애물·밀집 차량·짧은 통나무의 등장 확률 증가(단계당 12.5%p, 최대 75%). 일반/빠른 차량 2/4px/frame, 통나무 1/3px/frame. 나뭇잎 정지. 새 행 생성 시 적용.
- EASY: 파란 닭 술래가 플레이어를 추격하고 포획 시 게임오버. CPU에 안전한 후보가 없으면 사라졌다가 뒤쪽 안전 초원에서 재등장. SMART: 파란 닭 한 마리 자동 플레이, 동일 후보 평가 회로 공유, 충돌 시 종료 및 별도 SMART BEST 기록. 기본 이동 판단 8프레임, 위험 시 긴급 회피. 실제 최적 경로 보장 없음.
- 일반/쉬움 사람 점수 상위 12개, 전원/BTN3 리셋 시 삭제. Smart 최고 기록은 별도 저장. 게임 2/3 순위는 미구현.

## 다음 작업

V6 타이밍 개선 후보와 회귀 검증 계획은 ROADMAP.md에 정리했다. RTL 구현은 사용자 결정 후 시작한다.

## GitHub 작업 기준

현재 Git 작업 폴더에 V5 RTL 15개, 테스트벤치 7개와 XDC를 복사했고 해시가 인계본과 일치함을 확인했다. 기존 Vivado 프로젝트의 Design Sources 경로는 당시 imports/rtl을 가리킨다. 변경 후 Vivado가 검증하는 소스의 경로를 확인한다. 원격은 PS-Bora/FPAG_FinalProject이며 작업별 커밋과 푸시는 AGENTS.md의 GitHub 기록 규칙을 따른다.
