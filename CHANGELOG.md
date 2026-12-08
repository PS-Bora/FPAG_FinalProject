# 개발 이력

## 2026-12-05 V18 제출본

rtl/*.v, sim/*.v의 주석과 constraints/zybo.xdc의 주석 행을 제거해 문자 깨짐을 방지했다. V17과 주석 및 공백 정리 후 동일하다. deliverables/v18/Source.zip 전체 ASCII 및 ZIP 무결성 확인. 압축 해제 후 setup.tcl로 프로젝트 생성 또는 새 폴더에서 build.tcl로 재빌드한다.

C:/FPGA/DigitalSystemFinal/source/project/v18.xpr 생성 및 IP 출력 생성 확인. XSim tb_smart는 기본 시간 단위 누락 후 --timescale 1ns/1ps로 재실행하여 실패 없이 종료했다. submission에는 Source.zip과 V17 보드 ZIP과 바이트가 동일한 top.bit만 둔다. 재합성, 타이밍 재측정, 전체 회귀 및 실물 재시험은 생략했다.


2026-11-29 — V9 최종 설계 보고서를 Word와 PDF로 추가했다. 실제 RTL 발췌, 화면 캡처, 재현 절차, 배선 결과 및 실물 검증 상태를 수록했다. Word에서 내보낸 PDF 15쪽의 페이지 배치를 확인했다. 이번 변경은 문서 작업이며 RTL과 테스트벤치는 기존 V9 기준이다.

이 문서는 이전 소스 패키지 및 대화에서 확정된 기능의 요약이다. 상세 코드 비교는 history/의 ZIP과 docs/의 V1~V4 개발 보고서를 참고한다.

| 버전 | 핵심 구현/수정 |
|---|---|
| V1 | VGA 및 키패드, 32픽셀 타일, LFSR 맵, 도로/강/철도/초원, 충돌과 점수, FSM, 7-Segment. |
| No_For | game_core의 5개 반복문을 행별 직접 대입으로 전개. |
| V2 | 자동차 2종, 나무 군집, 연속 강, 나뭇잎, 철도 신호등, 픽셀 스크롤, 시작 안전 구역, 카메라 추적, 키 재배치, 메뉴와 순위, HUD 하향. |
| V3 | 50점 단위 확률 증가, 초반 차량 간격 및 속도 완화, 나뭇잎 고정, HOME 방향키로 일반 모드 시작, D 일시정지 안내, CPU 난이도와 일반 모드 분리. |
| V4 | 30점 단위 확률, 최대 연속 도로/강 8행, 통나무 길이 2종, 게임/모드 선택 분리, 게임별 순위, cpu_candidate.v 및 파란 닭 술래잡기. |
| V5 | Smart 자동 플레이, 기존 CPU 판단 회로 공유, 파란 닭 표시, 별도 최고 점수, tb_smart 추가. 수정 RTL: game_core, graph_mod, vga_renderer, text_renderer. |
| Codex 인계 | V5 소스 무변경, 지침/상태/개발 이력/강의 자료/이전 버전 패키지 정리. |

앞으로는 각 변경의 날짜, 요청, 파일 및 핵심 코드, 이전 동작과 변경 동작, 실제 검증 결과를 추가한다.

## 2026-11-28 V6 프레임 타이밍 개선

- rtl/game_core.v에서 마지막 유효 픽셀의 입력으로 이동·CPU 판단·충돌·맵 갱신을 한 클럭 안에 결정하던 경로를 분할했다. 이제 프레임 명령을 저장한 뒤 EASY 목표, CPU 후보 결과, 충돌을 순서대로 저장하고 네 픽셀 클럭 뒤 `frame_commit`에서 게임 상태와 화면용 데이터를 함께 갱신한다.
- sim/tb_game.v, sim/tb_cpu.v, sim/tb_progress.v와 sim/tb_smart.v의 검사 시점을 반영 클럭에 맞췄다. Smart 테스트에 프레임 경계 입력, 처리 중 입력, 리셋 검사를 추가했다. 새 sim/tb_vga_boundary.v에서 원본 Clocking Wizard와 VGA 카운터를 사용해 마지막 유효 픽셀 뒤 블랭킹 갱신을 검사한다.
- 원본 V5 프로젝트의 구현 보고서는 docs/FPGA_Report에 보존했다.
- Vivado 2020.2 배선 후 setup WNS +1.881 ns, hold WHS +0.155 ns, TNS·THS 0 ns, 위반 0건이다. 타이밍 요약·상세 경로·자원·methodology 보고서는 docs/FPGA_Report/v6에 저장했다. 중복 입력 클럭, 외부 지연 및 보드 재검증 항목은 PROJECT_STATUS.md에 기록했다.
- XSim 회귀 테스트 7개에서 실패 메시지가 없었다. 전체 tb_top 입력 재생 및 실물 보드 검증은 미완료다.

## 2026-11-28 V7 아이소메트릭과 이동 개선

- graph_mod의 VGA 주소 변환과 game_core의 지형 읽기 경로를 수정해 다이아몬드 투영과 높은 초원·수관을 표시한다. vga_renderer에서 높이에 따른 색과 겹침, 발 그림자를 그리며 HUD는 마지막에 그린다.
- game_core의 통나무 하차 순서를 목적 칸 정렬 → 차단 검사 → 충돌 판정으로 바꿨다. cpu_candidate와 CPU 수직 후보도 착지 좌표를 공유한다.
- CPU는 앞을 막는 나무의 옆을 따라 이동 방향을 유지하고 벽 끝에서 전진한다. Smart의 초원 목표를 중앙으로 조정했다. 후보 평가와 최종 선택 사이에 레지스터를 추가해 프레임 반영 주기를 유지했다.
- tb_cpu, tb_progress, tb_render에 벽 우회·중앙 복귀, 통나무 하차 및 캐릭터 깊이·점프 검사를 추가했다.
- Vivado 2020.2 배선 후 WNS +5.454 ns, WHS +0.075 ns, setup·hold 실패 각각 0/2,477, TNS·THS 0 ns. LUT 8,174개, FF 1,370개, BRAM·DSP 0개. XSim 테스트 7개 통과. 실물 보드 플레이는 미검증이다.

## 2026-11-28 V8 혼합 통나무와 추격 난이도

- rtl/game_core.v에서 강의 균일 길이 마스크를 혼합 마스크로 교체하고, 궤도상 같은 물체의 이웃 칸을 조회해 끝면 정보를 rtl/graph_mod.v를 통해 전달했다. rtl/vga_renderer.v에서 도로와 강의 물체를 윗면·옆면으로 그린다.
- 기존 추격 속도를 HARD에 배정하고 NORMAL과 EASY 이동 간격을 늘렸다. rtl/text_renderer.v의 메뉴와 현재 난이도, 순위 안내를 갱신했다. 추격자 이탈 시 후방 재등장 규칙과 행 번호 넘침 방지를 적용했다.
- OVER에서 지형별 오프셋과 열차 타이머를 갱신한다. 점수 영역만 음영 처리하고 나머지 문구 옆에는 글자 단위 그림자를 그린다.
- sim/tb_cpu.v, tb_game.v, tb_progress.v, tb_render.v에서 변경된 모드 선택·속도·재등장·배경 애니메이션·강 마스크·화면 색을 검사한다.
- 2026-11-29 검증 완료. XSim 테스트 7개 통과, Vivado 2020.2 배선 후 WNS +8.336 ns, WHS +0.100 ns, TNS·THS 0 ns, setup·hold 위반 각각 0/2,478. LUT 7,977개, FF 1,371개. 기존 입력 클럭 중복 정의 경고는 남아 있다. 실물 보드 플레이는 미검증이다.

## V9 — 2026-11-29

- 홈 이동키 배치에 등호와 방향 화살표를 추가했다. 글자 비율을 가로 2배·세로 3배로 조정하고, 메뉴 포함 텍스트 줄마다 배경 색을 절반 밝기로 합성한다. 모드 메뉴에서 2·3·4번을 묶었다. 관련 파일은 `rtl/font_rom.v`, `rtl/text_renderer.v`, `rtl/vga_renderer.v`다.
- 사람 공용 순위표를 `rtl/graph_mod.v`에서 다섯 모드별 테이블로 교체했다. 실제 1위가 있는 경우에만 금왕관이 나온다. `rtl/game_core.v`에서 모드 전환 시 스크롤 위치를 초기화한다.
- 플레이 영역 바깥을 단색으로 채우던 출력을 지형 예고·정지한 과거 행·측면 풀밭으로 바꿨다. `rtl/game_core.v`의 preview, departing, history가 진입과 퇴장 데이터를 관리한다.
- 고정 차량 마스크 순환을 `rtl/traffic_step.v` 기반의 도로별 양방향 차량 생성으로 바꿨다. 차량 출현과 크기의 확률을 따로 조절한다. `rtl/cpu_candidate.v`는 도로 끝에서 새 좌표 폭으로 예측한다.
- `sim/tb_cpu.v`, `sim/tb_game.v`, `sim/tb_progress.v`, `sim/tb_render.v`의 포트·기대값을 갱신하고 `sim/tb_v9.v`에 순위·생성·스크롤 경계 회귀를 추가했다.
- XSim 9종 통과. 추가한 `sim/tb_traffic.v`에서 도로 배열 변화 및 차량 출현·대형 비율 증가를 확인했다. Vivado 2020.2 배선 후 WNS +6.043 ns, WHS +0.031 ns, setup·hold 위반 0개로 비트스트림 생성 완료. 검증 자료는 `docs/FPGA_Report/v9/`와 `docs/v9_*.png`이다. 기존 클럭·핀 관련 경고와 실물 보드 확인은 남아 있다.

## 2026-11-29 V10 확대 화면

- rtl/graph_mod.v에서 플레이어 중심으로 타일 축을 (64,16), (0,32) 화면 픽셀로 투영한다. 10열이 화면 폭에 들어가고 전진은 화면 위쪽이다.
- rtl/game_core.v는 높이에 따라 행을 조회하고 수관 모서리를 깎는다. rtl/vga_renderer.v는 타일 경계, 차창·바퀴, 통나무 단면, 세 잎 사이 물, 기울어진 발 그림자, 하늘과 흙 단면을 그린다.
- sim/tb_v9.v의 예고 행 검사 좌표를 변경했다. XSim에서 tb_render, tb_game, tb_cpu, tb_progress, tb_rank, tb_smart, tb_v9, tb_traffic 실행. docs/v10_game.png는 일반 모드 9행을 지정해 캡처한 VGA 출력이다. V10 합성·타이밍·보드 플레이는 미검증이며 V9 프로젝트의 비트스트림은 이전 화면이다.

## 2026-11-29 V11 마름모 화면과 원화 스프라이트

rtl/graph_mod.v에서 한 칸의 두 화면 축을 (32,16), (-32,16)으로 맞췄다. rtl/vga_renderer.v는 행·열 경계에서 가로 3픽셀마다 점 하나를 찍는다. rtl/scenery_rom.v는 제공된 원화에서 추출한 버스·승용차·통나무·나무의 RGB444 색을 저장한다. rtl/scenery_lane.v와 rtl/game_core.v는 현재 행 및 앞을 가리는 이웃 행을 함께 읽어 바닥과 다른 높이로 물체를 표시한다.

Vivado Design Sources에는 루트 rtl의 scenery_lane.v, scenery_rom.v도 필요하다. XSim에서 tb_render, tb_v9, tb_game, tb_cpu, tb_progress, tb_rank, tb_smart, tb_traffic 실행 및 실패 메시지 부재를 확인했다. sim/tb_render.v에서 원화 네 종류의 표본 픽셀을 검사했다. docs/v11_game.png는 9행 일반 모드에서 캡처한 640×480 RGB444 출력이다. 합성 자원, 배선 타이밍, 실물 보드는 미확인이다.

## V12 — 2026-11-29 대각선 지형과 산림 배경

rtl/vga_renderer.v의 화면 고정 상하 절단선을 제거했다. 월드 x가 0보다 작은 쪽은 산과 숲, 640 이상인 쪽은 잔디 아래의 흙과 암석으로 이어진다. rtl/graph_mod.v의 화면 투영은 한 칸 48×24픽셀로 양쪽 지형을 함께 보여준다. 기존 점선 위상과 실제 32×32 충돌 타일은 유지한다.

rtl/valley_art.v는 산림 배경과 제공한 예시에서 추출한 열차 RGB444 데이터를 담는다. Vivado Design Sources에 이 파일을 포함해야 한다. rtl/game_core.v에서 열차의 이동 위치에 맞춰 그림 좌표를 계산하며, 지나간 빈 초원에 표시용 나무를 배치한다. 도로 차선, 물결, 흙 단면과 잔디 명암은 vga_renderer.v에서 그린다.

docs/v12_game.png는 일반 모드 9행과 열차 타이머 226을 지정해 XSim으로 캡처한 640×480 프레임이다. 투영 변경 뒤 게임·CPU·진행·순위·스마트·교통 회귀 6종을 실행했다. 최종 산림 및 열차 적용 후 프레임 캡처와 tb_render, tb_v9를 재실행했고 FAIL 메시지가 없었다. V12 합성 자원·배선 타이밍·실물 보드는 미검증이다.

## V13 — 2026-11-29 입체 열차와 Zybo 실행 파일

기존 선로 바닥 32행에 그리던 열차를 rtl/scenery_lane.v의 높이가 있는 스프라이트로 옮겼다. rtl/valley_art.v의 valley_train은 참고 그림의 기관차·객차 실루엣을 투명 배경 RGB444로 저장한다. rtl/game_core.v가 표시할 행별 열차 타이머를 전달하고 rtl/vga_renderer.v는 기존 지형물과 같은 깊이 순서로 합성한다.

일반 모드 9행·열차 타이머 226에서 캡처한 docs/v13_train.png와 V12 동일 장면을 비교했다. 변경된 픽셀 2,993개는 모두 x=309~424, y=186~260 안에 있다. XSim에서 렌더링·V9·게임·CPU·진행·순위·스마트·교통 검사 8종 실행 및 실패 메시지 부재를 확인했다. sim/tb_render.v는 객차 지붕·바퀴와 진입 전·퇴장 후 투명 픽셀도 검사한다.

Vivado 2020.2에서 xc7z020clg400-1 합성·배치·배선·비트스트림 생성을 완료했다. 내부 WNS +6.477ns, WHS +0.067ns, TNS/THS 0ns. LUT 20,935개, 레지스터 4,564개. 기존 핀 버퍼·PS7 경고 및 외부 핀 지연 미지정이 남아 있다. 실물 보드 구동은 미확인이다. 보고서는 docs/FPGA_Report/v13/, 비트스트림 및 실행 안내 ZIP과 재빌드 소스 ZIP은 deliverables/v13/에 있다. 비트스트림 SHA-256은 EFAC6272FD153013C70D1C69F1F88AB5879F2FD051EED14C993B98AE77E58529이다.

## 2026-11-30 V14 VGA 출력 깨짐과 양방향 차량

사용자의 V13 실물 사진에서 움직이는 물체 주변의 깨짐과 밝게 뜨는 색을 확인했다. V13은 투영한 차량을 ROM의 가로 주소만 반대로 읽었고, 긴 조합 회로의 RGB와 블랭킹 선택 결과가 VGA 핀에 직접 연결돼 있었다. 사진으로 전기적 원인을 확정할 수는 없다.

- rtl/scenery_lane.v는 차량 종류와 진행 방향으로 서로 다른 버스·승용차 그림을 선택한다. 두 방향 모두 같은 레일 좌표계에서 차량 길이 방향 주소를 순서대로 읽는다. rtl/scenery_rom.v, rtl/valley_art.v의 그림은 scripts/make_v14_art.py로 다시 만들 수 있다. 참고 이미지에 맞춰 버스·승용차·통나무·수관·객차를 단순한 색면으로 그렸다. rtl/vga_renderer.v는 잔디와 물의 밝기를 낮추고 개구리밥과 물 사이의 색 차이를 유지한다.
- rtl/graph_mod.v, rtl/game_core.v, rtl/scenery_lane.v, rtl/pixel_stage.v에서 월드 좌표, 행 데이터, ROM 주소를 차례로 레지스터에 저장한다. rtl/top_zybo.v에서 색과 블랭킹을 맞춘 뒤 RGB·수평·수직 동기를 같은 픽셀 클럭에 출력한다. 보드 top은 PIPE=1이며 조합 기준 모델과 기존 단위 검사에서는 PIPE=0을 사용한다.
- sim/tb_v14_cars.v에서 32칸 도로의 마지막·첫 칸에 걸친 버스, 빈 칸, 승용차를 양방향 16,384개 샘플로 검사했다. sim/tb_v14_scan.v는 Clocking Wizard 모델과 보드 top을 사용해 800×524 전체 주사에서 기준 RGB·동기를 대조한다. 기본 방향과 10행의 방향을 뒤집은 장면 각각 419,200클럭, 307,200 유효 픽셀, 불일치 0개였다. docs/v14_game.png는 양방향 차량 장면에서 top 출력으로 캡처했다.
- XSim에서 위 2개 및 기존 tb_render, tb_v9, tb_game, tb_cpu, tb_progress, tb_rank, tb_smart, tb_traffic, tb_vga_boundary를 실행했다. 실패 메시지는 없었다. 새 RTL·테스트벤치 금지 문법을 검사했다.
- Zybo Z7-20 / Vivado 2020.2, 배선 후 WNS +7.085ns, WHS +0.041ns, TNS·THS 0ns, setup·hold 실패 0/9,236개. LUT 18,513개(34.80%), 레지스터 4,986개(4.69%). 보고서는 docs/FPGA_Report/v14/, 보드용 및 재빌드용 ZIP은 deliverables/v14/에 있다. 기존 클럭 중복·키패드 버퍼·PS7 경고와 외부 핀 지연 미지정이 남아 있다. V14의 아날로그 VGA 선명도와 색감은 같은 실물 모니터에서 확인해야 한다.

## 2026-11-30 V15 점선 바닥, 통나무 탑승과 철도 신호등

- rtl/vga_renderer.v에서 초원 칸의 교대 명암을 단색 684(RGB444)로 바꾸고 기존 1점·2픽셀 간격의 경계를 남겼다. rtl/graph_mod.v가 퇴장 범위와 첫 3월드픽셀을 지면 데이터와 같은 단계로 전달한다. 뒤쪽은 지형·물체를 함께 절반 밝기로 그리고 끝선은 243으로 표시한다.
- scripts/make_v14_art.py의 통나무 끝면을 ROM 좌표 기준 10×17에서 15×29로 키웠다. rtl/scenery_rom.v를 재생성했다. 통나무 길이와 운반·충돌 마스크는 동일하다. rtl/scenery_lane.v에서 나오는 발판 표시를 rtl/game_core.v에서 실제 선택된 스프라이트에 맞춰 전달해 닭의 몸과 발이 발판 위에 온전히 그려진다.
- 철도 신호등은 각 철도 행의 0 기준 10열(월드 x=320~351)에 세운다. rtl/scenery_lane.v가 받침·기둥·적녹등을 그리고 불투명한 기차 픽셀을 우선한다. 기존 열차 타이머 120~275 구간을 적색으로 표시한다. rtl/game_core.v에서 사람의 목적지 몸 너비가 신호등 칸에 걸리면 위치와 거리를 되돌린다. rtl/cpu_candidate.v도 같은 열을 막아 술래와 Smart 후보에 적용한다.
- sim/tb_progress.v에서 정면·옆 진입 차단, CPU 차단과 옆 칸 통과를 검사했다. sim/tb_render.v에서 직립 신호등의 적녹 전환, 열차 통과, 통나무 위 머리와 발, 땅의 점선과 퇴장 영역 음영을 검사했다. 최종 XSim 11종 완료. sim/tb_v14_scan.v의 기본·RIDING 장면은 각각 419,200클럭, 유효 픽셀 307,200개에서 비교 불일치 0건이었다. docs/v15_game.png와 docs/v15_riding.png는 보드 top의 RGB 출력 캡처다.
- Vivado 2020.2, xc7z020clg400-1 배선 후 WNS +4.613ns, WHS +0.072ns, TNS·THS 0ns, setup·hold 실패 각각 0/9,255. LUT 19,040개(35.79%), 레지스터 5,005개(4.70%). 비트스트림 생성 및 ZIP 원본 일치 확인. 보고서는 docs/FPGA_Report/v15/, 실행 파일은 deliverables/v15/에 있다. 기존 클럭 중복·키패드 버퍼·PS7 경고가 남아 있으며 V15 실물 보드 검증은 미실행이다.

## 2026-11-30 V16 초원 점선 가시성

- V15 실물에서 오른쪽 초원의 점선이 잘 보이지 않는다는 보고를 받고 동일 장면의 VGA 출력을 비교했다. V15 캡처에도 오른쪽의 점은 있지만 기본 풀색 684와 점선 674(RGB444)의 차이는 녹색 한 단계뿐이었다. rtl/vga_renderer.v의 초원 점을 563으로 바꿨다. 풀색, 1픽셀 두께, 가로 3픽셀당 한 점인 간격, 다른 지형의 점선은 유지했다.
- 화면 y가 3의 배수인 줄에는 맵 좌표가 직전 줄보다 2픽셀 증가한다. 초원에서만 현재 좌표가 32 경계 바로 다음 값 1이면 건너뛴 경계를 표시한다. 모든 원점 나머지 32개와 y=1~479에 대해 직전 줄과 타일 번호가 달라지는 조건과 일치함을 독립 산술 검사로 확인했다.
- sim/tb_render.v에서 오른쪽 위의 행 경계와 오른쪽 아래의 열 경계, 다음 줄에 중복되지 않는지와 점 사이의 빈 픽셀을 확인했다. docs/v16_game.png는 보드 top의 640×480 RGB 출력 캡처다. docs/v15_game.png와 비교한 동일 장면에서 원래 초원 점 3,085픽셀 및 그 음영 1,417픽셀만 색이 바뀌었다. 음영을 제외한 점선색 픽셀 수는 1~4사분면 순서대로 827, 753, 541, 964였다.
- 추가 XSim 장면에서 플레이어 x를 336에서 338로 바꿔 카메라 원점이 1맵픽셀 이동한 경우를 검사했다. 이전 경계식이 거짓인 위치에서 새로 표시된 음영 없는 초원 점은 1~4사분면 각각 209, 189, 144, 240개였다. 두 장면 모두 419,200클럭·유효 307,200픽셀 대조 불일치 0개. 기존 XSim 11종, 소스 ZIP의 RTL·테스트벤치 32개 일치, 주석을 제외한 금지 문법 검사 통과.
- Vivado 2020.2에서 Zybo Z7-20 비트스트림 생성 완료. 배선 후 WNS +5.413ns, WHS +0.049ns, TNS·THS 0ns, setup·hold 위반 각각 0/9,257. LUT 19,058개, 레지스터 5,007개. docs/FPGA_Report/v16/에 보고서 보관. 기존 클럭·핀·PS7 경고 및 외부 핀 지연 미지정이 남아 있다. deliverables/v16/ 보드 ZIP의 비트스트림과 원본이 일치한다. V16 실물 모니터의 점선 가시성은 미확인이다.

## 2026-11-30 V17 7세그먼트 제거

- rtl/top_zybo.v와 rtl/graph_mod.v에서 7세그먼트 출력 ssd[6:0]·ssdcat, 점수 표시 인스턴스와 세그먼트 전용 RTL 3개를 제거했다. constraints/zybo.xdc에서 해당 JD 제약 8개만 삭제했다.
- VGA HUD 및 모드별 기록은 기존 4자리 점수 데이터를 사용한다. 최상위 또는 그래프 모듈을 연결하는 테스트벤치 5개의 포트를 맞췄다.
- XSim 회귀 11종을 실행했다. 보드 top 출력의 419,200클럭과 307,200 유효 픽셀 비교에서 불일치가 0개였고, 동일 장면의 V16 캡처와 V17의 RGB 값도 모두 일치했다. tb_top은 elaboration까지 확인했다. RTL과 테스트벤치의 금지 문법 검사 및 소스 ZIP의 29개 Verilog 파일 일치 검사를 통과했다.
- Vivado 2020.2 배선 및 비트스트림 생성 완료. 보드 I/O 36→28개, LUT 19,059개, 레지스터 4,968개. WNS +3.701ns, WHS +0.074ns, TNS·THS 0ns. 보고서는 docs/FPGA_Report/v17/, 보드 ZIP 및 재빌드 소스는 deliverables/v17/에 있다. 기존 Vivado 경고가 남아 있으며 V17 실물 테스트는 미실행이다.

## 2026-12-06 V5 2D 화면 복원
main의 game_core와 vga_renderer를 XSim으로 실행해 일반 모드 VGA 307200픽셀을 docs/v5_2d.png에 저장하고 최근접 방식으로 v5_2d_large.png를 만들었다. 화면 확인 완료. 현재 RTL 및 제출본 변경 없음.

## V18 Vivado 소스 폴더 제출본

project_01.srcs에 맞춰 V18 Source.zip의 RTL, 테스트벤치, 제약 및 XCI 31개를 deliverables/v18/v18.srcs.zip에 담았다. 기준 폴더와 상대 경로가 일치하고 ZIP의 무결성과 파일 내용이 V18 원본과 일치함을 확인했다. 영문 경로 C:/FPGA/DigitalSystemFinal/v18_srcs에도 폴더와 ZIP을 저장했다. 기존 submission/top.bit가 V17 비트파일과 바이트 단위로 동일함을 확인했다. 새 비트파일 생성이나 Vivado 재빌드는 수행하지 않았다.
