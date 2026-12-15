// mock 카메라 영상. 서버·로봇 없이 카메라 칸을 확인하려고, <img src> 로 바로 뜨는 움직이는 SVG(data URL)를 낸다.
// 실제 영상(MJPEG, API 8.4)과 같은 640×480 이다. 장면은 그림일 뿐 실제 설비·로봇 좌표와 맞추지 않는다.
import type { CameraName } from '../api/video'

const W = 640
const H = 480

/** 화면 위 글자·녹화 표시 (실제 영상에는 없다. mock 임을 알린다) */
function hud(label: string): string {
  return `
  <g font-family="ui-monospace, Menlo, monospace" font-size="14" fill="#e6f1ef">
    <rect x="12" y="12" width="250" height="26" rx="4" fill="#000" fill-opacity="0.55"/>
    <circle cx="28" cy="25" r="5" fill="#ff4d4f">
      <animate attributeName="opacity" values="1;0.15;1" dur="1.2s" repeatCount="indefinite"/>
    </circle>
    <text x="40" y="30">MOCK · ${label}</text>
    <rect x="${W - 162}" y="${H - 38}" width="150" height="26" rx="4" fill="#000" fill-opacity="0.55"/>
    <text x="${W - 150}" y="${H - 20}">640×480 · 15fps</text>
  </g>`
}

/** 화면 전체에 흐르는 주사선. 영상이 멈췄는지 한눈에 보이게 한다 */
const scanline = `
  <rect x="0" y="0" width="${W}" height="3" fill="#fff" fill-opacity="0.07">
    <animate attributeName="y" values="0;${H}" dur="4s" repeatCount="indefinite"/>
  </rect>`

/** 머리 카메라(C920): 리드 스크류 이송축을 비스듬히 내려다본 장면. 이송 블록이 좌우로 오간다 */
function frontScene(): string {
  const bolts = [200, 320, 440]
    .map(
      (x, i) => `
    <g transform="translate(${x} 352)">
      <circle r="15" fill="#6b7480" stroke="#2b3139" stroke-width="2"/>
      <polygon points="-9,-5 0,-10 9,-5 9,5 0,10 -9,5" fill="#8a939e"/>
      <line x1="-16" y1="0" x2="16" y2="0" stroke="${i === 0 ? '#ff7a45' : '#ffd84d'}" stroke-width="3"
        transform="rotate(${i === 0 ? 28 : 0})"/>
    </g>`,
    )
    .join('')
  return `
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#1d2329"/>
      <stop offset="1" stop-color="#0d1013"/>
    </linearGradient>
    <linearGradient id="rail" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#b9c1c9"/>
      <stop offset="1" stop-color="#5d666f"/>
    </linearGradient>
    <pattern id="thread" width="10" height="16" patternUnits="userSpaceOnUse">
      <rect width="10" height="16" fill="#8d959e"/>
      <line x1="0" y1="16" x2="10" y2="0" stroke="#4b525a" stroke-width="3"/>
    </pattern>
  </defs>
  <rect width="${W}" height="${H}" fill="url(#bg)"/>
  <!-- 작업대 -->
  <polygon points="40,400 600,400 640,480 0,480" fill="#2a2f35"/>
  <!-- 베이스 프레임 -->
  <rect x="70" y="300" width="500" height="100" rx="6" fill="#3a4148" stroke="#20252a" stroke-width="3"/>
  <!-- 가이드 레일 두 줄과 리드 스크류 -->
  <rect x="90" y="250" width="460" height="10" rx="3" fill="url(#rail)"/>
  <rect x="90" y="286" width="460" height="10" rx="3" fill="url(#rail)"/>
  <rect x="90" y="266" width="460" height="16" fill="url(#thread)">
    <animate attributeName="x" values="90;80;90" dur="0.6s" repeatCount="indefinite"/>
  </rect>
  <rect x="70" y="240" width="24" height="64" fill="#24292e"/>
  <rect x="546" y="240" width="24" height="64" fill="#24292e"/>
  <!-- 모터 -->
  <rect x="20" y="248" width="52" height="48" rx="4" fill="#15191d" stroke="#444c54"/>
  <!-- 이송 블록 -->
  <g>
    <animateTransform attributeName="transform" type="translate" values="0 0;300 0;0 0" dur="8s" repeatCount="indefinite"/>
    <rect x="130" y="226" width="90" height="82" rx="6" fill="#2f8f83" stroke="#1b5c54" stroke-width="3"/>
    <rect x="146" y="238" width="58" height="12" rx="2" fill="#a6e3da" fill-opacity="0.5"/>
  </g>
  <!-- 체결 볼트 (첫 번째는 토크 마킹이 어긋나 있다) -->
  ${bolts}
  <!-- 로봇 팔 끝이 화면 오른쪽 아래에서 들어온다 -->
  <g>
    <animateTransform attributeName="transform" type="translate" values="0 0;-6 4;0 0" dur="3s" repeatCount="indefinite"/>
    <path d="M640 420 L560 360 L520 372" stroke="#c9ced3" stroke-width="22" stroke-linecap="round" fill="none"/>
    <circle cx="520" cy="372" r="14" fill="#555d66"/>
  </g>`
}

/** 손목 카메라(D405 색 영상): 볼트 하나를 가까이서 본 장면. 팔이 조금씩 흔들리고 조준선이 겹친다 */
function wristScene(): string {
  return `
  <defs>
    <radialGradient id="plate" cx="0.5" cy="0.45" r="0.75">
      <stop offset="0" stop-color="#5a636c"/>
      <stop offset="1" stop-color="#1b1f23"/>
    </radialGradient>
    <radialGradient id="head" cx="0.4" cy="0.35" r="0.8">
      <stop offset="0" stop-color="#d2d7dc"/>
      <stop offset="1" stop-color="#6c747c"/>
    </radialGradient>
  </defs>
  <rect width="${W}" height="${H}" fill="url(#plate)"/>
  <g>
    <animateTransform attributeName="transform" type="translate" values="0 0;5 -3;-4 2;0 0" dur="2.6s" repeatCount="indefinite"/>
    <!-- 와셔·볼트 머리 -->
    <circle cx="320" cy="240" r="128" fill="#4a5158" stroke="#2a2f34" stroke-width="4"/>
    <polygon points="320,140 407,190 407,290 320,340 233,290 233,190" fill="url(#head)" stroke="#3b4148" stroke-width="4"/>
    <!-- 육각 홈 (HEX3) -->
    <polygon points="320,212 344,226 344,254 320,268 296,254 296,226" fill="#1a1d20"/>
    <!-- 토크 마킹: 볼트 머리 위 선과 와셔 위 선이 어긋나 있다 -->
    <line x1="320" y1="150" x2="320" y2="204" stroke="#ff7a45" stroke-width="8" stroke-linecap="round" transform="rotate(28 320 240)"/>
    <line x1="320" y1="112" x2="320" y2="140" stroke="#ff7a45" stroke-width="8" stroke-linecap="round"/>
  </g>
  <!-- 조준선 -->
  <g stroke="#4de1c1" stroke-width="2" fill="none" opacity="0.9">
    <circle cx="320" cy="240" r="40">
      <animate attributeName="r" values="36;44;36" dur="1.6s" repeatCount="indefinite"/>
    </circle>
    <line x1="320" y1="180" x2="320" y2="210"/>
    <line x1="320" y1="270" x2="320" y2="300"/>
    <line x1="260" y1="240" x2="290" y2="240"/>
    <line x1="350" y1="240" x2="380" y2="240"/>
  </g>
  <g font-family="ui-monospace, Menlo, monospace" font-size="14" fill="#4de1c1">
    <rect x="12" y="${H - 38}" width="236" height="26" rx="4" fill="#000" fill-opacity="0.55"/>
    <text x="24" y="${H - 20}">eq-lin-01-b01 · 마킹 어긋남</text>
  </g>`
}

const LABEL: Record<CameraName, string> = { front: 'front · C920', wrist: 'wrist · D405 color' }

function svg(camera: CameraName): string {
  const scene = camera === 'front' ? frontScene() : wristScene()
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${scene}${scanline}${hud(LABEL[camera])}</svg>`
}

const cache: Partial<Record<CameraName, string>> = {}

/** mock 카메라 영상 주소 (data URL). 같은 카메라면 같은 주소를 돌려준다 */
export function mockVideoUrl(camera: CameraName): string {
  return (cache[camera] ??= `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg(camera))}`)
}
