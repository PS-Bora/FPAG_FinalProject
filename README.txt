V17 — Zybo Z7-20
7세그먼트 회로와 JD 핀 할당을 제거했다. 게임 점수는 VGA에서 확인한다.
보드 실행 파일과 전체 재빌드 소스는 deliverables/v17/에 있다.

V16 — Zybo Z7-20
초원의 점선 표시를 개선한 보드 파일과 실행 안내는 deliverables/v16/Crossy_Road_V16_board.zip에 있다. 같은 폴더에 전체 재빌드용 소스 ZIP이 있다.

V15 — Zybo Z7-20
보드용 비트스트림과 한글 실행 안내는 deliverables/v15/Crossy_Road_V15_board.zip, 재빌드용 전체 소스는 같은 폴더의 Crossy_Road_V15_source.zip이다.
철도 중앙의 직립 신호등은 보행을 막는다. 뒤쪽 짙은 초록 경계 너머는 퇴장 영역이다. docs/v15_game.png와 docs/v15_riding.png는 VGA 출력 시뮬레이션이다.

V14 — Zybo Z7-20 VGA 출력과 양방향 차량
보드 실행 파일과 한글 안내는 deliverables/v14/Crossy_Road_V14_board.zip에 있다. 재생성용 소스 ZIP과 빌드 안내는 같은 폴더에 있다.
양방향 도로를 표시한 시뮬레이션 VGA 캡처는 docs/v14_game.png, 검증 결과는 PROJECT_STATUS.md의 V14 절을 참고한다.

V9 — Zybo Z7-20
현재 프로젝트는 C:/FPGA/Crossy_V9/project/v9.xpr이며, 소스 기준은 루트 rtl/ 전체(traffic_step.v 포함)이다.
순위 화면은 게임 선택에서 7, 길건너 친구들의 모드별 순위는 1 일반 / 2 쉬움 / 3 보통 / 4 어려움 / 5 스마트로 선택한다.
검증 기록과 버전별 변경은 PROJECT_STATUS.md, CHANGELOG.md를 참고한다.

V8 — Zybo Z7-20
현재 적용 및 검증 기록은 PROJECT_STATUS.md의 V8 절과 docs/FPGA_Report/v8을 참고한다.
모드 선택: 1 일반, 2 쉬움, 3 보통, 4 어려움, 5 Smart. 아래는 V5 인계 기록이다.

Crossy Road V5 - SMART MODE / Zybo Z7-20 / Verilog-2001
기준: Crossy_Road_Zybo_V4.zip

1. 적용
- 기존 V4 프로젝트 백업. Design Sources의 game_core.v, graph_mod.v,
  vga_renderer.v, text_renderer.v 네 파일만 교체.
- cpu_candidate.v 등 나머지 RTL 11개, XDC 및 Clocking Wizard는 변경 없음.
- 새 프로젝트는 rtl 폴더의 15개 .v 파일, constraints/zybo.xdc를 추가.
  Design Top은 top, 기존 clk_wiz_0 IP 설정 125 MHz -> 25.17397 MHz, reset/locked 유지.
- Simulation Sources에 sim/tb_smart.v 추가 가능. 다른 6개 테스트벤치는 V4 원본.
  tb_smart를 Simulation Top으로 지정하면 Clocking Wizard 없이 graph_mod 검증 가능.
- Run Synthesis -> Run Implementation -> Generate Bitstream -> Program Device.
- ZIP은 소스 패키지이며 .xpr, .bit 및 Clocking Wizard IP 자체는 포함하지 않음.

2. 조작
- HOME에서 A -> SELECT GAME에서 1 -> SELECT MODE에서 5: SMART MODE.
- 1 GENERAL, 2 EASY CPU TAG, 3 NORMAL TBD, 4 HARD TBD는 기존과 동일.
- Smart에서는 파란 닭 한 마리만 등장하며 방향키 조작 없이 자동 전진.
- D 일시정지, B 재개, C 재시작, 일시정지/종료 화면 A 홈.
- 게임오버에서 B 모드 선택, C 같은 모드 다시 시작.
- 충돌/화면 이탈 시 종료. CPU 재등장 없음. FINAL SCORE 및 SMART BEST 표시.
- SMART BEST는 완료한 Smart 실행 중 최고 점수이며 C 재시작/홈 이동에도 유지.
  BTN3 리셋 또는 전원 차단 시 삭제. 기존 일반/쉬움 사람 점수 순위에는 추가되지 않음.

3. 구현
- difficulty==2를 Smart 모드로 사용 (기존 2비트 포트 유지).
- 기존 CPU 이동 후보 5개와 우회 후보 2개를 그대로 공유. cpu_candidate.v는 바이트 동일.
- 기존 술래잡기에서는 CPU 좌표와 플레이어의 다음 위치, Smart에서는 현재 플레이어
  좌표와 위쪽 가상 목표(0행)를 선택. 실제 이동은 1~15행에 제한.
- 8프레임마다 일반 이동 판단, 현재 위치가 위험하면 즉시 회피 후보 검사.
- smart_choice 레지스터에서 판단 결과를 저장하고 기존 방향 명령으로 변환.
  이동, 통나무 운반, 나뭇잎, 충돌, 스크롤 및 점수 규칙은 기존 플레이어와 공유.
- 파란 닭은 플레이어 좌표 레지스터를 사용하며 별도 추격 CPU는 비활성.
- 30점 단위 난이도, 최대 8행 연속 지형, 차량/통나무 속도 및 길이 모두 V4 유지.
- 스마트 목표/이동 환경이 술래잡기와 달라 실제 추격 능력과 동일한 수치 평가는 아님.
  국소 후보 선택 방식이므로 막히거나 반복 이동할 수 있으며 최적 경로를 보장하지 않음.
- 새로운 행의 LFSR 상태는 V4처럼 재시작 후에도 이어지므로 매번 이후 맵이 달라질 수 있음.

4. 검증
- VALIDATION.txt: 실제 소스 비교, 금지 문법 검사, 독립 모델 검사 결과.
- HDL 시뮬레이터/Vivado가 없어 실제 Verilog 컴파일 및 시뮬레이션, FPGA 합성/보드 검증 미실행.
- 실제 Smart 점수는 보드에서 실행하여 확인할 것. 임의의 예상 점수는 제시하지 않음.
- V4_FEATURES.txt: 이전 버전의 기능과 설정에 대한 참고 설명 (V4 당시 적용 지침 포함).
