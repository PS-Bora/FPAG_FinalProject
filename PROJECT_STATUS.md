# 현재 상태 — V18

## 2026-12-05 V18 제출본

rtl/*.v, sim/*.v의 주석과 constraints/zybo.xdc의 주석 행을 제거해 문자 깨짐을 방지했다. V17과 주석 및 공백 정리 후 동일하다. deliverables/v18/Source.zip 전체 ASCII 및 ZIP 무결성 확인. 압축 해제 후 setup.tcl로 프로젝트 생성 또는 새 폴더에서 build.tcl로 재빌드한다.

C:/FPGA/DigitalSystemFinal/source/project/v18.xpr 생성 및 IP 출력 생성 확인. XSim tb_smart는 기본 시간 단위 누락 후 --timescale 1ns/1ps로 재실행하여 실패 없이 종료했다. submission에는 Source.zip과 V17 보드 ZIP과 바이트가 동일한 top.bit만 둔다. 재합성, 타이밍 재측정, 전체 회귀 및 실물 재시험은 생략했다.


## 2026-11-30 V17 7세그먼트 제거

- rtl/top_zybo.v와 rtl/graph_mod.v에서 7세그먼트 출력 ssd[6:0]·ssdcat, 점수 표시 인스턴스와 세그먼트 전용 RTL 3개를 제거했다. constraints/zybo.xdc에서 해당 JD 제약 8개만 삭제했다.
- VGA HUD 및 모드별 기록은 기존 4자리 점수 데이터를 사용한다. 최상위 또는 그래프 모듈을 연결하는 테스트벤치 5개의 포트를 맞췄다.

- XSim 회귀 11종을 실행했다. 보드 top 출력의 419,200클럭과 307,200 유효 픽셀 비교에서 불일치가 0개였고, 동일 장면의 V16 캡처와 V17의 RGB 값도 모두 일치했다. tb_top은 elaboration까지 확인했다. RTL과 테스트벤치의 금지 문법 검사 및 소스 ZIP의 29개 Verilog 파일 일치 검사를 통과했다.

- Vivado 2020.2 배선 및 비트스트림 생성 완료. 보드 I/O 36→28개, LUT 19,059개, 레지스터 4,968개. WNS +3.701ns, WHS +0.074ns, TNS·THS 0ns. 보고서는 docs/FPGA_Report/v17/, 보드 ZIP 및 재빌드 소스는 deliverables/v17/에 있다. 기존 Vivado 경고가 남아 있으며 V17 실물 테스트는 미실행이다.

# 현재 상태 — V16

## 2026-11-30 V16 초원 점선 가시성

- V15 실물에서 오른쪽 초원의 점선이 잘 보이지 않는다는 보고를 받고 동일 장면의 VGA 출력을 비교했다. V15 캡처에도 오른쪽의 점은 있지만 기본 풀색 684와 점선 674(RGB444)의 차이는 녹색 한 단계뿐이었다. rtl/vga_renderer.v의 초원 점을 563으로 바꿨다. 풀색, 1픽셀 두께, 가로 3픽셀당 한 점인 간격, 다른 지형의 점선은 유지했다.
- 화면 y가 3의 배수인 줄에는 맵 좌표가 직전 줄보다 2픽셀 증가한다. 초원에서만 현재 좌표가 32 경계 바로 다음 값 1이면 건너뛴 경계를 표시한다. 모든 원점 나머지 32개와 y=1~479에 대해 직전 줄과 타일 번호가 달라지는 조건과 일치함을 독립 산술 검사로 확인했다.
- sim/tb_render.v에서 오른쪽 위의 행 경계와 오른쪽 아래의 열 경계, 다음 줄에 중복되지 않는지와 점 사이의 빈 픽셀을 확인했다. docs/v16_game.png는 보드 top의 640×480 RGB 출력 캡처다. docs/v15_game.png와 비교한 동일 장면에서 원래 초원 점 3,085픽셀 및 그 음영 1,417픽셀만 색이 바뀌었다. 음영을 제외한 점선색 픽셀 수는 1~4사분면 순서대로 827, 753, 541, 964였다.

- 추가 XSim 장면에서 플레이어 x를 336에서 338로 바꿔 카메라 원점이 1맵픽셀 이동한 경우를 검사했다. 이전 경계식이 거짓인 위치에서 새로 표시된 음영 없는 초원 점은 1~4사분면 각각 209, 189, 144, 240개였다. 두 장면 모두 419,200클럭·유효 307,200픽셀 대조 불일치 0개. 기존 XSim 11종, 소스 ZIP의 RTL·테스트벤치 32개 일치, 주석을 제외한 금지 문법 검사 통과.

- Vivado 2020.2에서 Zybo Z7-20 비트스트림 생성 완료. 배선 후 WNS +5.413ns, WHS +0.049ns, TNS·THS 0ns, setup·hold 위반 각각 0/9,257. LUT 19,058개, 레지스터 5,007개. docs/FPGA_Report/v16/에 보고서 보관. 기존 클럭·핀·PS7 경고 및 외부 핀 지연 미지정이 남아 있다. deliverables/v16/ 보드 ZIP의 비트스트림과 원본이 일치한다. V16 실물 모니터의 점선 가시성은 미확인이다.

# 현재 상태 — V15

## 2026-11-30 V15 점선 바닥, 통나무 탑승과 철도 신호등

- rtl/vga_renderer.v에서 초원 칸의 교대 명암을 단색 684(RGB444)로 바꾸고 기존 1점·2픽셀 간격의 경계를 남겼다. rtl/graph_mod.v가 퇴장 범위와 첫 3월드픽셀을 지면 데이터와 같은 단계로 전달한다. 뒤쪽은 지형·물체를 함께 절반 밝기로 그리고 끝선은 243으로 표시한다.
- scripts/make_v14_art.py의 통나무 끝면을 ROM 좌표 기준 10×17에서 15×29로 키웠다. rtl/scenery_rom.v를 재생성했다. 통나무 길이와 운반·충돌 마스크는 동일하다. rtl/scenery_lane.v에서 나오는 발판 표시를 rtl/game_core.v에서 실제 선택된 스프라이트에 맞춰 전달해 닭의 몸과 발이 발판 위에 온전히 그려진다.
- 철도 신호등은 각 철도 행의 0 기준 10열(월드 x=320~351)에 세운다. rtl/scenery_lane.v가 받침·기둥·적녹등을 그리고 불투명한 기차 픽셀을 우선한다. 기존 열차 타이머 120~275 구간을 적색으로 표시한다. rtl/game_core.v에서 사람의 목적지 몸 너비가 신호등 칸에 걸리면 위치와 거리를 되돌린다. rtl/cpu_candidate.v도 같은 열을 막아 술래와 Smart 후보에 적용한다.
- sim/tb_progress.v에서 정면·옆 진입 차단, CPU 차단과 옆 칸 통과를 검사했다. sim/tb_render.v에서 직립 신호등의 적녹 전환, 열차 통과, 통나무 위 머리와 발, 땅의 점선과 퇴장 영역 음영을 검사했다. 최종 XSim 11종 완료. sim/tb_v14_scan.v의 기본·RIDING 장면은 각각 419,200클럭, 유효 픽셀 307,200개에서 비교 불일치 0건이었다. docs/v15_game.png와 docs/v15_riding.png는 보드 top의 RGB 출력 캡처다.

- Vivado 2020.2, xc7z020clg400-1 배선 후 WNS +4.613ns, WHS +0.072ns, TNS·THS 0ns, setup·hold 실패 각각 0/9,255. LUT 19,040개(35.79%), 레지스터 5,005개(4.70%). 비트스트림 생성 및 ZIP 원본 일치 확인. 보고서는 docs/FPGA_Report/v15/, 실행 파일은 deliverables/v15/에 있다. 기존 클럭 중복·키패드 버퍼·PS7 경고가 남아 있으며 V15 실물 보드 검증은 미실행이다.

# 현재 상태 — V14

## 2026-11-30 V14 VGA 출력 깨짐과 양방향 차량

사용자의 V13 실물 사진에서 움직이는 물체 주변의 깨짐과 밝게 뜨는 색을 확인했다. V13은 투영한 차량을 ROM의 가로 주소만 반대로 읽었고, 긴 조합 회로의 RGB와 블랭킹 선택 결과가 VGA 핀에 직접 연결돼 있었다. 사진으로 전기적 원인을 확정할 수는 없다.

- rtl/scenery_lane.v는 차량 종류와 진행 방향으로 서로 다른 버스·승용차 그림을 선택한다. 두 방향 모두 같은 레일 좌표계에서 차량 길이 방향 주소를 순서대로 읽는다. rtl/scenery_rom.v, rtl/valley_art.v의 그림은 scripts/make_v14_art.py로 다시 만들 수 있다. 참고 이미지에 맞춰 버스·승용차·통나무·수관·객차를 단순한 색면으로 그렸다. rtl/vga_renderer.v는 잔디와 물의 밝기를 낮추고 개구리밥과 물 사이의 색 차이를 유지한다.
- rtl/graph_mod.v, rtl/game_core.v, rtl/scenery_lane.v, rtl/pixel_stage.v에서 월드 좌표, 행 데이터, ROM 주소를 차례로 레지스터에 저장한다. rtl/top_zybo.v에서 색과 블랭킹을 맞춘 뒤 RGB·수평·수직 동기를 같은 픽셀 클럭에 출력한다. 보드 top은 PIPE=1이며 조합 기준 모델과 기존 단위 검사에서는 PIPE=0을 사용한다.
- sim/tb_v14_cars.v에서 32칸 도로의 마지막·첫 칸에 걸친 버스, 빈 칸, 승용차를 양방향 16,384개 샘플로 검사했다. sim/tb_v14_scan.v는 Clocking Wizard 모델과 보드 top을 사용해 800×524 전체 주사에서 기준 RGB·동기를 대조한다. 기본 방향과 10행의 방향을 뒤집은 장면 각각 419,200클럭, 307,200 유효 픽셀, 불일치 0개였다. docs/v14_game.png는 양방향 차량 장면에서 top 출력으로 캡처했다.
- XSim에서 위 2개 및 기존 tb_render, tb_v9, tb_game, tb_cpu, tb_progress, tb_rank, tb_smart, tb_traffic, tb_vga_boundary를 실행했다. 실패 메시지는 없었다. 새 RTL·테스트벤치 금지 문법을 검사했다.
- Zybo Z7-20 / Vivado 2020.2, 배선 후 WNS +7.085ns, WHS +0.041ns, TNS·THS 0ns, setup·hold 실패 0/9,236개. LUT 18,513개(34.80%), 레지스터 4,986개(4.69%). 보고서는 docs/FPGA_Report/v14/, 보드용 및 재빌드용 ZIP은 deliverables/v14/에 있다. 기존 클럭 중복·키패드 버퍼·PS7 경고와 외부 핀 지연 미지정이 남아 있다. V14의 아날로그 VGA 선명도와 색감은 같은 실물 모니터에서 확인해야 한다.

# 현재 상태 — V13

## V13 — 2026-11-29 입체 열차와 Zybo 실행 파일

기존 선로 바닥 32행에 그리던 열차를 rtl/scenery_lane.v의 높이가 있는 스프라이트로 옮겼다. rtl/valley_art.v의 valley_train은 참고 그림의 기관차·객차 실루엣을 투명 배경 RGB444로 저장한다. rtl/game_core.v가 표시할 행별 열차 타이머를 전달하고 rtl/vga_renderer.v는 기존 지형물과 같은 깊이 순서로 합성한다.

일반 모드 9행·열차 타이머 226에서 캡처한 docs/v13_train.png와 V12 동일 장면을 비교했다. 변경된 픽셀 2,993개는 모두 x=309~424, y=186~260 안에 있다. XSim에서 렌더링·V9·게임·CPU·진행·순위·스마트·교통 검사 8종 실행 및 실패 메시지 부재를 확인했다. sim/tb_render.v는 객차 지붕·바퀴와 진입 전·퇴장 후 투명 픽셀도 검사한다.

Vivado 2020.2에서 xc7z020clg400-1 합성·배치·배선·비트스트림 생성을 완료했다. 내부 WNS +6.477ns, WHS +0.067ns, TNS/THS 0ns. LUT 20,935개, 레지스터 4,564개. 기존 핀 버퍼·PS7 경고 및 외부 핀 지연 미지정이 남아 있다. 실물 보드 구동은 미확인이다. 보고서는 docs/FPGA_Report/v13/, 비트스트림 및 실행 안내 ZIP과 재빌드 소스 ZIP은 deliverables/v13/에 있다. 비트스트림 SHA-256은 EFAC6272FD153013C70D1C69F1F88AB5879F2FD051EED14C993B98AE77E58529이다.

# 현재 상태 — V12

## V12 — 2026-11-29 대각선 지형과 산림 배경

rtl/vga_renderer.v의 화면 고정 상하 절단선을 제거했다. 월드 x가 0보다 작은 쪽은 산과 숲, 640 이상인 쪽은 잔디 아래의 흙과 암석으로 이어진다. rtl/graph_mod.v의 화면 투영은 한 칸 48×24픽셀로 양쪽 지형을 함께 보여준다. 기존 점선 위상과 실제 32×32 충돌 타일은 유지한다.

rtl/valley_art.v는 산림 배경과 제공한 예시에서 추출한 열차 RGB444 데이터를 담는다. Vivado Design Sources에 이 파일을 포함해야 한다. rtl/game_core.v에서 열차의 이동 위치에 맞춰 그림 좌표를 계산하며, 지나간 빈 초원에 표시용 나무를 배치한다. 도로 차선, 물결, 흙 단면과 잔디 명암은 vga_renderer.v에서 그린다.

docs/v12_game.png는 일반 모드 9행과 열차 타이머 226을 지정해 XSim으로 캡처한 640×480 프레임이다. 투영 변경 뒤 게임·CPU·진행·순위·스마트·교통 회귀 6종을 실행했다. 최종 산림 및 열차 적용 후 프레임 캡처와 tb_render, tb_v9를 재실행했고 FAIL 메시지가 없었다. V12 합성 자원·배선 타이밍·실물 보드는 미검증이다.

# 현재 상태 — V11

## 2026-11-29 V11 마름모 화면과 원화 스프라이트

rtl/graph_mod.v에서 한 칸의 두 화면 축을 (32,16), (-32,16)으로 맞췄다. rtl/vga_renderer.v는 행·열 경계에서 가로 3픽셀마다 점 하나를 찍는다. rtl/scenery_rom.v는 제공된 원화에서 추출한 버스·승용차·통나무·나무의 RGB444 색을 저장한다. rtl/scenery_lane.v와 rtl/game_core.v는 현재 행 및 앞을 가리는 이웃 행을 함께 읽어 바닥과 다른 높이로 물체를 표시한다.

Vivado Design Sources에는 루트 rtl의 scenery_lane.v, scenery_rom.v도 필요하다. XSim에서 tb_render, tb_v9, tb_game, tb_cpu, tb_progress, tb_rank, tb_smart, tb_traffic 실행 및 실패 메시지 부재를 확인했다. sim/tb_render.v에서 원화 네 종류의 표본 픽셀을 검사했다. docs/v11_game.png는 9행 일반 모드에서 캡처한 640×480 RGB444 출력이다. 합성 자원, 배선 타이밍, 실물 보드는 미확인이다.

# 현재 상태 — V10 확대 화면

## 2026-11-29 V10 확대 화면

- rtl/graph_mod.v에서 플레이어 중심으로 타일 축을 (64,16), (0,32) 화면 픽셀로 투영한다. 10열이 화면 폭에 들어가고 전진은 화면 위쪽이다.
- rtl/game_core.v는 높이에 따라 행을 조회하고 수관 모서리를 깎는다. rtl/vga_renderer.v는 타일 경계, 차창·바퀴, 통나무 단면, 세 잎 사이 물, 기울어진 발 그림자, 하늘과 흙 단면을 그린다.
- sim/tb_v9.v의 예고 행 검사 좌표를 변경했다. XSim에서 tb_render, tb_game, tb_cpu, tb_progress, tb_rank, tb_smart, tb_v9, tb_traffic 실행. docs/v10_game.png는 일반 모드 9행을 지정해 캡처한 VGA 출력이다. V10 합성·타이밍·보드 플레이는 미검증이며 V9 프로젝트의 비트스트림은 이전 화면이다.
# 현재 상태 — V9 모드별 순위와 확장 지형

최종 설계 보고서는 `docs/FPGA_길건너친구들_V9_최종보고서.docx`와 같은 이름의 PDF에 있다. 소스 기준 커밋은 `22b1b6e`이며, 15쪽에 구현 순서·코드 위치·단계별 확인 방법과 기존 V9 검증 결과를 정리했다.

## 2026-11-29 V9 변경

- 게임 선택 화면에서 7을 누르면 순위 페이지로 들어간다. 길건너 친구들 순위에서 1 일반, 2 쉬움, 3 보통, 4 어려움, 5 스마트를 선택한다. 각 모드에 최대 12개를 보관하며 전원 리셋으로 초기화한다. 모드를 바꾸면 첫 페이지로 돌아가며, 기록이 있는 1위에 금왕관이 표시된다.
- `rtl/graph_mod.v`의 다섯 `rank_table`이 게임 종료 시 현재 모드 점수만 기록한다. 스마트의 메뉴 번호는 5, 기존 내부 인코딩은 2다. `rtl/text_renderer.v`의 홈·메뉴·HUD·순위 안내문에는 글자가 있는 줄에만 반투명 배경을 표시한다. 모드 메뉴는 일반 / 세 CPU 난이도 / 스마트로 묶었다. 글꼴과 화살표는 `rtl/font_rom.v`, 글자 비율·반투명 합성·왕관은 `rtl/vga_renderer.v`에서 처리한다.
- `rtl/game_core.v`의 `preview`는 앞으로 들어올 지형 20행을 저장한다. 스크롤마다 맨 앞 지형이 실제 행으로 진입한다. 진입 전에는 나무·차량·발판을 숨긴다. `departing`에는 퇴장 시작 프레임의 행 종류·차량/발판 마스크·위치·방향·기차 시각을 함께 저장한다. 퇴장한 행은 `history`에 18행까지 보관하며 전체 행이 카메라와 함께 이동한다. 양옆은 어두운 풀밭 타일이다.
- `rtl/traffic_step.v`는 도로가 한 타일 이동할 때 가려진 위치에서 난수를 읽어 다음 차량을 생성한다. 대형차는 정확히 두 칸, 소형차는 한 칸이다. 차 사이에는 최소 두 빈 칸을 둔다. 생성 가능한 칸에서 출현 확률은 0점에 3/16, 180점 이상에 9/16이며 생성된 차량 중 대형 비율은 1/8에서 7/8까지 오른다. 중간 단계는 30점마다 바뀐다. `rtl/cpu_candidate.v`의 도로 예측과 실제 충돌·그리기는 같은 32칸 도로 좌표를 사용한다.
- `sim/tb_v9.v`는 다섯 모드의 기록 쓰기·키 전환·왕관 출력, 생성 확률 경계와 양방향 대형차 연속성, 바퀴가 타일 경계를 지나는 프레임의 퇴장 스냅샷과 예고 행의 실제 진입을 검사한다.
- Vivado 프로젝트는 `C:/FPGA/Crossy_V9/project/v9.xpr`이다. V8 프로젝트를 열어 둔 경우 V9를 따로 열어야 한다.

### V9 검증 기록

- Vivado 2020.2 합성·배치·배선·비트스트림 생성 완료. 최종 보고서에서 WNS +6.043 ns, WHS +0.031 ns, TNS·THS 0 ns이며 setup·hold 위반은 각각 0/8,819이다. Slice LUT 15,113개(28.41%), 레지스터 4,579개(4.30%). 결과 파일은 `C:/FPGA/Crossy_V9/project/v9.runs/impl_1/top.bit`, 보고서는 `docs/FPGA_Report/v9/`다.
- XSim 9개(tb_cpu, tb_game, tb_progress, tb_rank, tb_render, tb_smart, tb_v9, tb_traffic, tb_vga_boundary)에서 완료와 FAIL 메시지 부재를 확인했다. 주석을 제외한 금지 문법 검사와 로컬 프로젝트의 rtl/sim/XDC 사본 대조도 통과했다.
- 기존 보드 입력 클럭 중복 정의, keypad 포트 버퍼 및 PS7 미사용 경고가 남아 있다. 입력·출력 지연을 지정하지 않은 외부 핀의 보드 타이밍은 위 내부 타이밍 수치에 포함되지 않는다.

- `sim/tb_traffic.v`에서 같은 LFSR 시퀀스를 8,192 타일 동안 입력했다. 0점 조건은 845대 중 대형 100대, 180점 이상 조건은 1,801대 중 대형 1,315대였다. 고득점 도로의 32타일 단위 배열을 직전 배열과 비교했을 때 256회 모두 달랐다(첫 비교 기준은 빈 배열). 대형차 길이·중첩 검사도 통과했다.
- 최종 RTL의 640×480 RGB444 출력 307,200픽셀씩을 XSim으로 캡처했다. `docs/v9_home.png`, `docs/v9_game.png`, `docs/v9_rank.png`에서 확인할 수 있다. 순위 예시의 0123점은 시뮬레이션에 넣은 표시용 점수다. 실물 보드 플레이는 미검증이다.

## 2026-11-28 V8 변경

- 모드 메뉴 2 EASY, 3 NORMAL, 4 HARD의 평상시 이동 간격은 각각 24·16·8프레임이다. HARD는 V7 추격 속도다. 위험한 현재 칸에서의 즉시 회피는 공통이다. 내부 difficulty는 GENERAL=0, EASY=1, SMART=2, NORMAL=3, HARD=4로 game_core, graph_mod, text_renderer, vga_renderer 사이에서 3비트로 전달한다.
- CPU만 화면 아래로 이탈하거나 안전한 이동 후보가 사라지면 추격을 일시 중단한다. 뒤쪽 15·14·13행 순서로 중앙에 안전한 초원이 생기면 재등장한다. 플레이어 충돌과 CPU 포획이 게임오버 조건이다.
- game_core의 초기 강과 새 RIVER 행에 128px·64px 통나무를 함께 배치한다. 네 순환 마스크 모두 긴 통나무와 짧은 통나무를 포함하며 점수 단계가 오르면 짧은 통나무 비율이 높은 패턴의 선택 확률이 증가한다. 발판 판정과 표시는 같은 마스크를 사용한다.
- 차량과 통나무 윗면을 4픽셀 높이에서 읽는다. vga_renderer는 진행 방향과 실제 물체의 양 끝을 이용해 앞유리·등·바퀴, 나뭇결·절단면을 표시한다. 게임오버에서는 차·통나무·기차만 계속 움직이며 기록은 종료 프레임에 한 번 확정한다. 점수 주변을 반투명하게 어둡히고 글자에 그림자를 넣었다.
- 로컬 Vivado 프로젝트는 `C:/FPGA/Crossy_V8_Tag/project/v8.xpr`이다.


- 2026-11-29 검증 완료. XSim 테스트 7개 통과, Vivado 2020.2 배선 후 WNS +8.336 ns, WHS +0.100 ns, TNS·THS 0 ns, setup·hold 위반 각각 0/2,478. LUT 7,977개, FF 1,371개. 기존 입력 클럭 중복 정의 경고는 남아 있다. 실물 보드 플레이는 미검증이다.
- 생성된 비트스트림은 `C:/FPGA/Crossy_V8_Tag/project/v8.runs/impl_1/top.bit`이다. 실제 RGB 출력 캡처는 docs/v8_gameplay.png와 docs/v8_gameover.png, 보고서는 docs/FPGA_Report/v8에 있다.

## V7 화면과 이동

- `rtl/graph_mod.v`에서 화면 픽셀을 월드 좌표로 역투영한다. 기존 32×32 충돌 타일은 화면에서 폭 32, 높이 16픽셀의 마름모로 보인다. HUD와 메뉴는 화면 좌표를 사용한다.
- `rtl/game_core.v`의 표시 경로는 초원 윗면을 4픽셀 높이고 수관의 윗면·측면을 별도로 조회한다. `rtl/vga_renderer.v`는 지면 그림자, 수관과 캐릭터 간 깊이, 두 캐릭터 간 발 위치를 기준으로 겹침을 처리한다. 플레이어와 Smart의 이동 뒤 점프 높이는 최대 8픽셀이다.
- 강에서 앞·뒤 행으로 이동하면 현재 중심이 속한 열의 16번째 픽셀로 착지한다. 이 좌표에서 나무 차단·차량·물 충돌을 검사한다. 같은 통나무 위에 머물 때는 프레임마다 운반한다. CPU 앞·뒤 후보도 동일한 착지 좌표를 사용한다.
- EASY는 추격 목표를 유지한다. SMART는 열린 초원에서 중앙을 향하며 두 모드 모두 앞쪽 나무벽을 따라 안전 후보를 선택한다. 벽 끝에서는 앞 행으로 진입한다. 국소 우회 방식이므로 모든 미로 탈출을 보장하지 않는다.
- `sim/tb_cpu.v`는 중앙 양쪽에서의 복귀와 다섯 칸 벽을 따라 세 번 옆으로 이동한 뒤 전진하는 경로를 검사한다. `sim/tb_progress.v`는 x=319에서 초원 x=304로의 하차를, `sim/tb_render.v`는 전후 겹침과 점프 픽셀을 검사한다.


- Vivado 2020.2 배선 후 WNS +5.454 ns, WHS +0.075 ns, setup·hold 실패 각각 0/2,477, TNS·THS 0 ns. LUT 8,174개, FF 1,370개, BRAM·DSP 0개. XSim 테스트 7개 통과. 실물 보드 플레이는 미검증이다.
- 로컬 Vivado 프로젝트는 `C:/FPGA/Crossy_V7_Isometric/project/v7.xpr`, 생성된 비트스트림은 `project/v7.runs/impl_1/top.bit`이다. 배선 보고서는 docs/FPGA_Report/v7, 실제 RTL 화면 캡처는 docs/v7_gameplay.png에 있다.

## 2026-11-28 V6 변경

- 프레임 끝 입력과 Smart 후보를 보관하고, EASY 목표 좌표·CPU 후보 결과·충돌을 차례로 레지스터에 저장한다. 최초 입력 캡처 4픽셀 클럭 뒤, VGA 블랭킹 중에 상태·맵·좌표·점수 및 기록을 반영한다. RTL 변경은 rtl/game_core.v에 있다.
- 기존 입력 수집 시점을 유지해 경계의 새 키가 대기 중인 키보다 우선하며, 처리 중 새 키는 다음 프레임으로 전달된다. 타이밍 검증에는 원본 V5와 SHA-256이 같은 XDC 및 동일한 Clocking Wizard 설정을 사용한다.

- Vivado 2020.2에서 Zybo Z7-20 기본 합성·구현 전략을 적용해 배선을 완료했다. Setup WNS는 −6.337 ns에서 +1.881 ns로 8.218 ns 개선됐다. TNS는 −5,917.371 ns에서 0 ns로, setup 실패 엔드포인트는 1,043/2,234에서 0/2,326으로 줄었다. Hold WHS +0.155 ns, THS 0 ns, 실패 0/2,326이다.
- V6 최악 setup 경로는 u_graph/u_game/kind_reg[1][2]/C → u_graph/u_game/chosen_cpu_x_reg[0]/D이며, 요구 시간은 39.724 ns, 데이터 지연은 37.730 ns, 논리 46단계다. LUT 6,994개, FF 1,226개, BRAM·DSP 0개다. V6 보고서는 docs/FPGA_Report/v6에 있다.
- check_timing에서 클럭 없는 레지스터와 제약되지 않은 내부 엔드포인트는 각각 0개다. 외부 지연 미지정은 입력 5개, 출력 30개다.

- XSim에서 tb_game, tb_cpu, tb_progress, tb_smart, tb_rank, tb_render, tb_vga_boundary가 종료됐고 실패 메시지는 없었다. VGA 경계 테스트는 실제 V5 Clocking Wizard 모델에서 잠금 후 카운터를 마지막 유효 픽셀로 설정해 블랭킹 갱신과 프레임 한 번 반영을 확인했다. tb_top 전체 360 ms 입력 재생 및 실물 보드 재검증은 완료 범위에 포함되지 않았다.

## 2026-11-28 V5 Vivado 인계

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

보드에서 GENERAL·EASY·SMART 키 입력과 VGA 표시를 회귀 확인한다. V5와 V6에 공통으로 발생한 Vivado 경고 `Constraints 18-1055`도 검토한다. 기존 XDC의 `board_clk`가 Clocking Wizard의 입력 클럭 정의 `clk_board`를 덮어쓰므로, 무시된 제약과 실제 입력 지터를 확인해야 한다. methodology의 `LUTAR-1`은 top_zybo.v에서 조합된 비동기 리셋의 글리치 가능성을 보고했다. 보드 리셋 경로와 해제 시점도 확인한다. 미지정 입출력 지연은 키패드·VGA·7세그먼트의 실제 인터페이스 요구 사항과 대조한다. 전체 검증 기준은 ROADMAP.md에 있다.

## GitHub 작업 기준

V5 기준 커밋 `d040999`의 RTL 15개, 테스트벤치 7개와 XDC는 인계본과 해시가 일치했다. 기존 Vivado 프로젝트의 Design Sources는 당시 imports/rtl을 가리킨다. V6 검증에는 현재 작업 트리의 RTL을 복사한 별도 Vivado 프로젝트를 사용했다. 원격은 PS-Bora/FPAG_FinalProject이며 작업별 커밋과 푸시는 AGENTS.md의 GitHub 기록 규칙을 따른다.

## 2026-12-06 V5 2D 화면 복원
main의 game_core와 vga_renderer를 XSim으로 실행해 일반 모드 VGA 307200픽셀을 docs/v5_2d.png에 저장하고 최근접 방식으로 v5_2d_large.png를 만들었다. 화면 확인 완료. 현재 RTL 및 제출본 변경 없음.

## V18 Vivado 소스 폴더 제출본

project_01.srcs에 맞춰 V18 Source.zip의 RTL, 테스트벤치, 제약 및 XCI 31개를 deliverables/v18/v18.srcs.zip에 담았다. 기준 폴더와 상대 경로가 일치하고 ZIP의 무결성과 파일 내용이 V18 원본과 일치함을 확인했다. 영문 경로 C:/FPGA/DigitalSystemFinal/v18_srcs에도 폴더와 ZIP을 저장했다. 기존 submission/top.bit가 V17 비트파일과 바이트 단위로 동일함을 확인했다. 새 비트파일 생성이나 Vivado 재빌드는 수행하지 않았다.
