# 인수인계: 시뮬레이션 업무와 GCP 환경 마이그레이션

2026-11-05 · 김민우 (시뮬레이션 담당) · Jira [S15P31A201-173](https://ssafy.atlassian.net/browse/S15P31A201-173)

## 요약

시뮬레이션(Isaac Sim) 담당 김민우가 프로젝트를 떠납니다. 넘길 것은 두 가지입니다. 하나는 열려 있는 Jira 3건(-79, -80, -160)과 리뷰 대기 중인 MR !78입니다. 다른 하나는 김민우 개인 GCP 계정에서 돌아가는 Isaac Sim VM입니다. 이 VM은 계정과 함께 사라지며, 옮기지 않고 새 VM에 환경을 다시 구축합니다.

먼저 할 일 두 가지:

1. **새 시뮬 환경 구축하기.** GPU VM을 준비할 팀원을 정하고, 아래 [마이그레이션](#마이그레이션) 절차대로 의존성과 환경을 처음부터 구축합니다. 코드는 모두 develop에 있습니다.
2. **MR !78 리뷰·머지.** -79(가상 시연 데이터)의 마지막 MR이고 파이프라인은 통과했습니다. 머지하면 -79를 닫을 수 있습니다.

## 진행 중인 업무

열려 있는 티켓은 모두 에픽 [-74 디지털 트윈](https://ssafy.atlassian.net/browse/S15P31A201-74) 아래에 있습니다. 열린 MR은 !78 하나뿐이고, 나머지 MR(!52~!77)은 11/05까지 모두 머지됐습니다.

| Jira | 내용 | 현재 상태 | 다음 담당자가 할 일 |
| --- | --- | --- | --- |
| [-79](https://ssafy.atlassian.net/browse/S15P31A201-79) | 가상 시연 데이터 생성 (ACT용, 실물과 같은 형식) | [MR !78](https://lab.ssafy.com/s15-final/S15P31A201/-/merge_requests/78) 리뷰 대기, 파이프라인 통과, 리뷰어 미지정. `Closes -79` | 리뷰어 지정 → 머지하면 티켓이 자동으로 닫힙니다. 설비가 바뀌어도 -79를 다시 열지 않기로 했습니다(파이프라인 검증이 목적) |
| [-80](https://ssafy.atlassian.net/browse/S15P31A201-80) | 실기–가상 좌표 정합 | 툴체인저 v1 모델·TCP(작업점 116.1 mm)가 !73으로 머지됐습니다. 설비의 실측 형상은 아직 HW에서 받지 못했습니다 | HW가 설비 형상·치수를 보내면 `factory.sdf`에 반영합니다. 시뮬 `known_bits`에 SKT8을 추가합니다. 손목 카메라 HFOV는 실물 `camera_info`의 fx로 맞춥니다 |
| [-160](https://ssafy.atlassian.net/browse/S15P31A201-160) | 조종 클라이언트(디지털 리더), 공용 녹화기·변환기 | 시뮬 조종·녹화·변환과 실물용 구성(!60, !72, !77)이 모두 머지됐습니다. H200 로드 확인도 통과했습니다 | 실물 팔 1회 시험이 남았습니다. 버스 드라이버 담당(-172)과 AI 담당이 실행하고, 속도·관절 한계와 정지 동작은 사람이 정합니다. 주축이 막혔을 때 목표가 앞서 나가는 문제(stall lag)는 사람이 정해야 합니다 |

저장소에 올리지 못한 코드는 하나입니다. 실물 팔 관절 부호 확인 도구 `check_joint_signs.py`(읽기 전용)는 zip으로만 전달했습니다.

## 코드 구조와 실행 방법

자세한 설명은 [robot_isaac README](../robot/src/robot_isaac/README.md)에 있습니다. 이 절에는 어디서부터 보면 되는지와 자주 쓰는 명령만 적습니다.

| 위치 | 역할 |
| --- | --- |
| `robot/src/robot_description` | URDF/xacro, 메쉬, 공장 월드 `worlds/factory.sdf`. 기본 EE = 툴체인저 v1, 모터 6 없음(관절 5 = 주축). 시뮬은 `spindle_turns` 1(±2π), 실물은 ±20바퀴 |
| `robot/src/robot_moveit_config` | MoveIt 설정, SRDF, `ee_goal_server.py`(EE 목표 IK 액션), `reach_check.py`, `plan_check.py` |
| `robot/src/robot_isaac` | Isaac 장면(`isaac_moveit.py`), MQTT 지시 실행(`sim_mission.py`), 자동 시연(`auto_demo.py`), 실행 스크립트 `scripts/` |
| `robot/src/mm_connectivity` | 조종 relay(`/teleop/joint_target` → JTC)와 에피소드 녹화기(MCAP) |
| `robot/src/mm_interfaces` | `MoveEndEffector` 액션, `StartEpisode`/`StopEpisode` 서비스 |
| `robot/tools/dataset` | MCAP → LeRobot v3.0 변환기 `convert.py` (관절 5개, deg, 주축은 에피소드 시작 기준 누적 각도) |
| `robot/tools/teleop_web` | 브라우저 조종 화면(키보드 TCP 조종, 손목·측면 카메라) |
| `robot/tools/mock_server` | stub 서버와 EMQX 브로커 실행 `broker_up.sh` |

명령은 모두 VM에서 실행합니다. `S=~/ws73/install/robot_isaac/share/robot_isaac/scripts`로 두고, 작업 공간이 `~/ws`가 아니면 앞에 `ROS_WS=<경로>`를 붙입니다.

```bash
# Isaac 컨테이너 (재)생성: 시연 대기 위치(정차 위치 0.925 의 0.5 m 뒤), 측면 카메라 켜기 (S15P31A201-199)
ISAAC_SPAWN=0.425,0,0 ISAAC_SIDE_CAMERA=1 ISAAC_PUBLIC_IP=$(tailscale ip -4) $S/isaac_up.sh

# 조종·녹화 모드. 자동 시연은 녹화 전에 정차 위치까지 전진한다
ROS_WS=$HOME/ws73 $S/moveit_up.sh teleop:=true spawn:=0.425,0,0 rosbridge:=true foxglove:=true

# MQTT 지시 실행 모드 (teleop 과 동시에 못 켭니다). 주행이 없어 Isaac 을 ISAAC_SPAWN=0.925,0,0 으로 띄운다
$S/moveit_up.sh mission:=true spawn:=0.925,0,0 rosbridge:=true foxglove:=true

# 자동 시연 5회 + 장면 무작위화 → LeRobot 변환
ros2 run robot_isaac auto_demo.py --ros-args -p episodes:=5 -p seed:=300 -p scene:=true
~/venvs/a201-dataset/bin/python robot/tools/dataset/convert.py ~/episodes/<에피소드들> --repo-id ... --out ...
```

알아두면 좋은 점:

- 재부팅하면 systemd `isaac-moveit`이 `~/ws`(11/02 트리)로 MoveIt을 띄웁니다. 이 트리에는 조종 화면 영상이 없으므로, 위의 `ws73` 명령으로 다시 띄웁니다. 다시 띄울 때 나오는 spawner의 "Failed to configure controller"는 무시해도 됩니다.
- 컨테이너를 새로 만들면 보통 65초 동안 화면이 검게 나옵니다. `~/isaac_cache`가 없으면 셰이더를 다시 컴파일하느라 약 6분이 걸리는데, 멈춘 것처럼 보여도 기다리면 됩니다.
- 팔을 몸쪽으로 당기면 실제 자기충돌로 Servo가 멈춥니다. `/teleop/go_ready`를 부르면 풀립니다.
- Isaac만 재시작했다면 `moveit_up.sh`도 다시 실행해야 합니다. 제어기가 Isaac 안에서 돌기 때문입니다.
- 저장소 `.gitignore`에 `__pycache__`가 없습니다. 커밋할 때는 `git add`에 경로를 직접 지정합니다.
- SSAFY 망에서는 22번 등 비표준 포트와 UDP가 막혀 있습니다. SSH는 IAP 터널(`gcloud compute start-iap-tunnel <VM> 22 --local-host-port=localhost:2222`)로, 화면 스트리밍은 Tailscale로 접속합니다. 조종 화면은 IAP 터널 9090→9091(rosbridge), 8080→8081(영상)로 엽니다.

## 현재 GCP 환경

VM은 김민우 개인 계정의 무료 크레딧($300)으로 운영합니다. 11/05 기준으로 켜져 있고, 디스크 193 GB 중 155 GB를 씁니다. 아래 값은 모두 11/05에 VM에서 직접 확인했습니다.

| 항목 | 값 |
| --- | --- |
| 프로젝트 / 영역 | `ssafy-a201-513108` / `asia-northeast3-a` (서울) |
| 인스턴스 | `instance-20261029-130946`, `g2-standard-8` (8 vCPU), NVIDIA L4 24 GB, 드라이버 595.99.02 |
| OS / ROS | Ubuntu 24.04, ROS 2 Jazzy + MoveIt 2 (호스트에 설치) |
| 디스크 | `pd-balanced` 200 GB, 부트 디스크 1개 |
| 고정 IP | `isaac-l4-static-ip` 34.158.209.94 |
| Tailscale | `gcp-isaac` 100.82.141.60 (김민우의 tailnet) |
| 컨테이너 | `isaac-sim` (`nvcr.io/nvidia/isaac-sim:6.2.0`, 31.9 GB, 환경변수 `ISAAC_SPAWN=0.875,0,0`, `ISAAC_SIDE_CAMERA=1`), `a201-emqx` (`emqx/emqx:5.8.6`, 127.0.0.1:1883). 둘 다 자동 재시작 |
| 자동 실행 | systemd `isaac-moveit` (켜짐) → `~/ws`의 `moveit_up.sh rosbridge:=true foxglove:=true` |
| 지금 도는 것 | tmux `isaac:0`에서 `~/ws73` 조종 모드 (`teleop:=true spawn:=0.875,0,0`) |
| 방화벽 | `isaac-stream` (TCP 49100, UDP 47998, 허용 IP 1.230.230.84 / 211.192.210.28), `allow-iap-rosbridge` (IAP → TCP 9090, 8080) |
| 포트 | rosbridge 9090, foxglove_bridge 8765 (`foxglove.sdk.v1`만 받음), web_video_server 8080 |

VM에만 있는 것은 원본 녹화(`~/episodes`, 105 GB), 변환한 시험 데이터셋(`~/datasets`, 약 40 MB), 브랜치별 시험 overlay(`~/ws*`)뿐입니다. 모두 파이프라인 확인용이라 옮기지 않습니다. H200 로드 확인에 쓴 `tentative_1104`는 11/04에 H200 `~/sim_data`로 옮겨 두었습니다.

## H200에 남긴 파일

팀 H200 서버(JupyterLab 터미널)에 김민우가 만든 파일입니다. 필요 없으면 정리합니다. 실험 결과는 `SIMULATOR.md`와 [-140](https://ssafy.atlassian.net/browse/S15P31A201-140) 덧글에 기록돼 있습니다.

| 경로 | 내용 |
| --- | --- |
| `~/cuda-compat` | `cuda-compat-13-0`(580.196.07) .deb를 푼 것. Isaac Lab 3.0(CUDA 13)을 드라이버 570에서 돌리려고 만들었습니다 |
| `~/isaac_env.sh` | 위 경로를 `LD_LIBRARY_PATH`에 넣는 환경 스크립트 |
| `~/so101_usd` | 공식 SO-101 URDF를 USD로 변환한 것 (Isaac Lab kit-less 시험) |
| `~/so101_render.py` | SO-101 + 640×480 카메라 2대 렌더 시험 스크립트 |
| `~/sim_data` | 시뮬 데이터셋 불러오기 확인용 (`tentative_1104`, `h200_check`) |

Isaac Lab 3.0 자체를 어디에 설치했는지는 기록이 없습니다. -140 덧글을 확인합니다. conda `lerobot` 환경은 AI 파트의 학습 환경이라 정리 대상이 아닙니다.

## 마이그레이션

지금 VM은 옮기지 않고, 새 VM에 의존성과 환경을 처음부터 구축합니다. 코드는 모두 develop에 머지돼 있고, VM의 데이터는 파이프라인 확인용 시험 데이터라서 보관할 필요가 없습니다. 의미 있는 데이터셋은 HW 설비가 확정된 뒤 새 환경에서 만듭니다.

### 의존성 목록 (11/05 VM 기준)

| 구분 | 패키지 | 버전·비고 |
| --- | --- | --- |
| OS | Ubuntu 24.04 | |
| GPU | `nvidia-driver-595`, `nvidia-container-toolkit` | 595.99.02, 1.20.1. RT 코어가 있는 GPU 필요(L4급, H200 불가) |
| 컨테이너 | `docker.io` | 29.1.3. 이미지 `nvcr.io/nvidia/isaac-sim:6.2.0`, `emqx/emqx:5.8.6` |
| ROS 2 Jazzy (apt) | 아래 `apt install` 줄 | MoveIt Servo, `web_video_server`, `realsense2_camera`, `image_transport_plugins`는 README "처음 설정"에 없던 것 |
| 그 외 ROS 의존성 | `rosdep install --from-paths robot/src --ignore-src -y` | `simulation_interfaces` 등 package.xml에 적힌 것 |
| 빌드 | `build-essential`, `python3-colcon-common-extensions`, `tmux` | |
| 변환기 venv | `robot/tools/dataset/requirements.txt` | lerobot 0.6.2(@3991580a), mcap 1.6.0, mcap-ros2-support 0.6.0. 설치 결과 torch 2.11.0, torchcodec 0.11.1, av 15.1.0 |
| 원격 접속 | `tailscale` | 1.104.4. SSAFY 망에서 화면 스트리밍용 |

```bash
sudo apt install ros-jazzy-ros-base ros-jazzy-moveit ros-jazzy-moveit-servo ros-jazzy-pick-ik \
  ros-jazzy-ros2-controllers ros-jazzy-controller-manager ros-jazzy-ros2controlcli ros-jazzy-xacro \
  ros-jazzy-rosbridge-suite ros-jazzy-foxglove-bridge ros-jazzy-web-video-server \
  ros-jazzy-image-transport-plugins ros-jazzy-realsense2-camera \
  ros-jazzy-slam-toolbox ros-jazzy-navigation2 ros-jazzy-nav2-bringup \
  build-essential python3-colcon-common-extensions tmux
```

### GCP 최초 세팅

지금 VM과 같은 설정입니다(11/05에 `gcloud ... describe`로 확인).

| 항목 | 값 |
| --- | --- |
| 영역 | `asia-northeast3-a` (서울) |
| 머신 | `g2-standard-8` (8 vCPU, RAM 32 GB) + `nvidia-l4` 1개 |
| 디스크 | 부트 `pd-balanced` 200 GB, 이미지 Ubuntu 24.04 LTS (`ubuntu-os-cloud`, `ubuntu-2404-lts-amd64`) |
| 호스트 유지보수 | `TERMINATE` (GPU VM은 실시간 이전 불가), 자동 재시작 켬, 표준(스팟 아님) |
| 네트워크 | `default` VPC, 프리미엄 등급, 네트워크 태그 `isaac`, 고정 외부 IP |

1. 프로젝트를 만들고 결제 계정을 연결한 뒤 Compute Engine API를 켭니다. 결제 계정은 유료로 업그레이드해야 합니다. 무료 체험 상태에서는 GPU를 쓸 수 없고, 업그레이드해도 남은 크레딧은 그대로 씁니다
2. 할당량 메뉴에서 `GPUS_ALL_REGIONS`와 서울 영역 `NVIDIA_L4_GPUS`가 1 이상인지 확인합니다. 0이면 증가를 요청합니다
3. 고정 IP, VM, 방화벽을 만듭니다

```bash
gcloud config set project <프로젝트 ID>
gcloud config set compute/zone asia-northeast3-a

# 고정 외부 IP (VM을 다시 만들어도 주소가 그대로)
gcloud compute addresses create isaac-l4-static-ip --region asia-northeast3

# VM
gcloud compute instances create isaac-l4 \
  --machine-type g2-standard-8 --accelerator type=nvidia-l4,count=1 \
  --maintenance-policy TERMINATE --provisioning-model STANDARD \
  --image-family ubuntu-2404-lts-amd64 --image-project ubuntu-os-cloud \
  --boot-disk-size 200GB --boot-disk-type pd-balanced \
  --address isaac-l4-static-ip --tags isaac

# Isaac 화면 스트리밍 (WebRTC): 내 IP에서만
gcloud compute firewall-rules create isaac-stream --direction INGRESS \
  --allow tcp:49100,udp:47998 --source-ranges <내 공인 IP>/32 --target-tags isaac

# SSAFY 망에서 조종 화면용 IAP 터널 (rosbridge 9090, 영상 8080)
gcloud compute firewall-rules create allow-iap-rosbridge --direction INGRESS \
  --allow tcp:9090,tcp:8080 --source-ranges 35.235.240.0/20
```

4. SSH 키를 만들어 VM 메타데이터의 SSH 키에 공개키를 넣습니다. 접속은 `ssh -i <키> <사용자>@<고정 IP>`입니다. SSAFY 망에서는 22번이 막혀 있으므로 IAP 터널을 씁니다: `gcloud compute start-iap-tunnel isaac-l4 22 --local-host-port=localhost:2222` 후 `ssh -p 2222 -i <키> <사용자>@localhost`. 22번은 기본 규칙 `default-allow-ssh`가 IAP 대역도 허용합니다
5. 화면 스트리밍은 UDP가 필요해서 SSAFY 망에서는 직접 닿지 않습니다. VM과 내 PC를 Tailscale에 넣고, Isaac을 `ISAAC_PUBLIC_IP=$(tailscale ip -4)`로 띄웁니다. 그렇지 않으면 접속은 돼도 화면이 검게 나옵니다
6. 서울 영역은 L4 재고가 없어 VM 시작이 실패할 때가 있습니다(11/04 STOCKOUT, 다시 시도해서 성공). 안 쓸 때는 `gcloud compute instances stop isaac-l4`로 중지합니다. 중지해도 디스크와 고정 IP 요금은 나갑니다

### 새 환경 구축

1. 위 "GCP 최초 세팅"으로 VM을 만듭니다
2. NVIDIA 드라이버, Docker, NVIDIA Container Toolkit, ROS 2 Jazzy를 설치하고, 위 `apt install`과 `rosdep`을 실행합니다
3. [robot_isaac README](../robot/src/robot_isaac/README.md)의 "처음 설정"대로 이미지를 받고 빌드합니다
4. 변환기 venv를 만듭니다: `python3 -m venv ~/venvs/a201-dataset` 후 `pip install -r robot/tools/dataset/requirements.txt`
5. "GCP 최초 세팅" 4~5단계대로 SSH(IAP 터널)와 Tailscale 접속을 확인합니다
6. `install_autostart.sh`로 부팅 시 자동 실행을 켭니다. dev 서버 MQTT 비밀번호는 담당 팀원이 관리합니다. 파일에 두지 않고, 실행할 때 환경 변수 `MQTT_PASSWORD`로 넘깁니다

### 검증 체크리스트 (새 환경)

- [ ] `nvidia-smi`에서 GPU가 보이고, `docker ps`에 `isaac-sim`과 `a201-emqx`가 떠 있습니다
- [ ] `ISAAC_SPAWN=0.425,0,0 ISAAC_SIDE_CAMERA=1 ISAAC_PUBLIC_IP=$(tailscale ip -4) $S/isaac_up.sh`을 실행하고, WebRTC 클라이언트 화면에 장면이 나옵니다
- [ ] `ros2 control list_controllers`에 제어기 3개가 active로 나오고, `plan_check.py plan`이 9/9 성공합니다
- [ ] 조종 화면(`teleop_web`)에서 팔이 움직이고 손목·측면 영상이 나옵니다
- [ ] `auto_demo.py`를 `episodes:=2 scene:=true`로 돌린 뒤 `convert.py`로 변환하고 LeRobotDataset으로 불러옵니다
- [ ] 재부팅 후 `isaac-moveit` 서비스가 자동으로 올라옵니다

지금 VM과 고정 IP, 방화벽은 김민우가 계정을 정리할 때 함께 지웁니다.

## 미결 사항과 알려진 문제

아래 항목은 아직 결정되지 않았거나 다른 파트의 답을 기다리는 중입니다. 명세와 코드가 다르면 임의로 맞추지 말고 담당자에게 확인합니다.

| 항목 | 기다리는 것 / 현재 상태 |
| --- | --- |
| 시뮬레이터 운영 방식 | `SIMULATOR.md` D12는 GCP 크레딧으로 약 2주 운영하는 조건이었고, 그 기간이 끝났습니다. 이후 운영 방법은 다음 시뮬 담당자가 정합니다 |
| 제어기 구성 | 설계 문서(`hardware-architecture.md`, `software-architecture.md`)는 `arm_controller`(관절 1~4) + `spindle_controller`(관절 5)입니다. 시뮬은 `arm_controller`(관절 1~5) + 빈 `gripper_controller`를 씁니다. -136에 기록만 했고 정하지 않았습니다 |
| 설비 형상·치수, 락 핀 위치(커플링 Z42), 목 지름 Ø9.5 | HW 담당이 실측해서 보내주기로 했습니다 (-80) |
| 십자 비트 | 11/17 실물 비트가 다시 바뀌었습니다. 툴헤드 구멍에 중간쯤 끼워져 툴헤드 끝에서 58 mm 나옵니다. 시뮬 툴 모델 기본값을 이 비트로 바꿨습니다 (`tool:=phillips_ph2`, TCP 132.1 mm, -206). 11/16의 110 mm 비트(TCP 169.1 mm, -199)는 뺐습니다. 소켓은 `tool:=hex_socket_8mm`. 일자 비트는 아직 없습니다. ⚠️ MVP 시나리오 규격(`Docs/spec/mvp-scenario.md`)의 비트는 아직 `SKT8`입니다 |
| TCP 프레임 이름 | 명세 `frames.md` F-1은 `<ee>_tcp`인데, 코드는 `gripper_frame_link`를 유지했습니다. !73에서 물어봤고 아직 답이 없습니다 |
| `gripper_link` 관성 | 공식 값에 없는 모터 6과 집게가 들어 있습니다. 빈 `gripper` 관절과 `gripper_controller`도 남아 있습니다 |
| 데이터셋 형식 | 관절 5개(`shoulder_pan`~`wrist_flex` + 주축 `wrist_roll`), 도 단위, `gripper.pos` 없음, 주축은 에피소드 시작 기준 누적 각도입니다. 11/04에 AI 파트와 잠정 합의만 한 상태라 확정이 필요합니다. 이 형식으로 H200에서 불러오기는 11/04에 통과했습니다. 주축 기준은 드라이버 담당과도 맞춰야 합니다. ID5 스핀들 모드는 전원을 끄면 풀리므로, 기동할 때마다 다시 설정해야 합니다 |
| 팔 관절 게인 | Isaac은 stiffness 100 / damping 10이고 Gazebo는 p 20, i 0.1, d 0.5입니다. 둘 다 임시 값이고, 실물 데이터 없이는 튜닝하지 않기로 했습니다 |
| 시뮬 속도 | 측면 카메라를 켜면 실시간 대비 약 0.40배(RTF)로 돕니다. 병목은 Isaac 메인 스레드라 GPU를 키워도 나아지지 않습니다. `ISAAC_RENDER_HZ=30`이면 0.67~0.74배까지 오르지만 카메라 Hz가 낮아집니다 |
| SIMULATOR.md | 결정 D12(Gazebo → GCP Isaac Sim)는 MR !40에 기록했습니다. VM을 다른 곳으로 옮기면 이 문서의 "실행 환경"도 같이 고칩니다 |
| dev 백엔드 배포 | dev EMQX는 11/03에 손으로 다시 만들었습니다. `a201-dev-deploy`를 다시 돌렸을 때 EMQX도 다시 만들어지는지는 확인하지 않았습니다. 시뮬용 `sim-01` 계정은 BE(박윤진)가 만드는 중입니다 |

## 참고

- 저장소: [robot_isaac README](../robot/src/robot_isaac/README.md), [robot_description README](../robot/src/robot_description/README.md), [dataset README](../robot/tools/dataset/README.md), [SIMULATOR.md](./SIMULATOR.md)
- Jira: [-74 디지털 트윈 에픽](https://ssafy.atlassian.net/browse/S15P31A201-74). -160 에는 11/02 계획과 결정을 담은 코멘트가, -80 에는 실물 관절 부호를 확인한 코멘트(298668)가 있습니다
- MR: [!78](https://lab.ssafy.com/s15-final/S15P31A201/-/merge_requests/78)(열림), [!73](https://lab.ssafy.com/s15-final/S15P31A201/-/merge_requests/73), [!77](https://lab.ssafy.com/s15-final/S15P31A201/-/merge_requests/77), [!71](https://lab.ssafy.com/s15-final/S15P31A201/-/merge_requests/71), [!60](https://lab.ssafy.com/s15-final/S15P31A201/-/merge_requests/60)
- 연락처: AI·ACT 서진주, HW·실물 로봇 이승민, BE 박윤진, FE·EE 권태혁, 인프라 박민영
