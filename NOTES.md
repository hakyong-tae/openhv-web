# OpenHV Web (OpenRA engine, .NET WASM)

브라우저에서 돌아가는 OpenHV — OpenRA 엔진의 .NET 8 WebAssembly(Blazor) 빌드.
Rosebud의 정적 export(`rosebud.ai/play/hv-openra`)를 캡처해 재호스팅. 코드 GPLv3, 콘텐츠 100% 오픈(OpenHV).

## 출처 & 라이선스

| 구성요소 | 출처 | 라이선스 |
|---|---|---|
| OpenRA 엔진 (.NET WASM) | github.com/OpenRA/OpenRA (Rosebud WASM 포트 빌드) | GPLv3 |
| OpenHV 모드/콘텐츠 (hv.oramod) | github.com/OpenHV/OpenHV | GPLv3 (코드) + CC (아트/사운드) |
| 캡처 원본 | rosebud.ai/play/hv-openra (playground-gateway) | 정적 export |

- **EA/레드얼럿 에셋 없음** — boot-config.json이 `modId: hv`, `content: null` (RA .mix 파일 스테이징 안 함)
- GPL 준수: 게임 페이지에 OpenRA/OpenHV 소스 링크 표기할 것
- "Command & Conquer"/"Red Alert" 상표 사용 금지 (게임명은 OpenHV로)

## 실행

```bash
export PATH="$HOME/.nvm/versions/node/v23.11.0/bin:$PATH"
npm run dev    # → http://localhost:3023
```

## 파일 구조

```
openhv-web/
├── index.html              ← 부트 오케스트레이터 (Blazor.start → VFS 스테이징 → 엔진 init → 셸맵 → 게임루프)
├── vite.config.js          ← port 3023, COOP/COEP 헤더 (wasm 스레딩)
├── crawl.sh                ← 게이트웨이에서 빌드 재캡처용
├── downloader.cjs          ← (미사용) Puppeteer 방식 — 직접 curl이 가능해서 crawl.sh로 대체
└── public/
    ├── boot-config.json    ← modId=hv, requiredPaths (OpenHV 프로파일)
    ├── asset-bundles.json  ← mods-bundle.bin 내부 오프셋 인덱스 (16 entries)
    ├── VERSION             ← {DEV_VERSION}
    ├── _framework/         ← .NET 런타임 + 어셈블리 229개 (dotnet.native.wasm, OpenRA.*.wasm 등)
    ├── assets/mods-bundle.bin  ← 117MB: hv.oramod(115MB) + common.oramod + yaml들
    ├── js/                 ← 인터롭 6개 (webgl/input/font/audio/game-loop/persistent-fs)
    └── glsl/               ← 셰이더 12개
```

총 ~146MB.

## 부트 아키텍처 (index.html)

1. `boot-config.json` 로드 → OpenHV 프로파일 적용
2. `Blazor.start()` → .NET 런타임 + 어셈블리 로드 (`_framework/blazor.boot.json` 매니페스트, sha256 integrity 체크)
3. **VFS 스테이징**: Emscripten MEMFS에 파일 기록
   - 엔진 파일: VERSION, glsl 셰이더, settings.yaml (인라인 생성)
   - `mods-bundle.bin` 1회 fetch 후 asset-bundles.json 오프셋으로 슬라이스 → `/openra/mods/`에 기록
   - `persistent-fs.js`: IndexedDB로 세이브/설정 영속화
4. `Step_InitEngineAsync('hv')` → 셸맵 스텝 루프 → `Step_StartLoop`
5. 부트 상태는 `window.OpenRABootState` (phase/status/error) + `document.body.dataset.bootState`로 노출
   - `?smoke=1` 스모크 모드: 엔진 init까지만 (CI/검증용)
   - `?nocache=1`: 에셋 캐시 무시

## 수정 내역 (원본 대비)

- Rosebud `ScriptsLoader-Universal.js` (텔레메트리) 제거
- `loadBootResource` 재작성 훅 제거 — 어셈블리를 `assets/_framework/` → `_framework/` 한곳으로 통합
  (원본 게이트웨이는 두 경로 다 서빙했지만 pdb 등 일부 타입이 재작성 안 돼 integrity 오류 발생)

## Verse8 업로드 메모

- 146MB — V8 GitLab 직접 업로드 부적합 (40MB WASM도 불안정했음, Maple Maze 사례)
- 경로: Netlify Drop(dist) + V8 리다이렉트 (freedoom-web 패턴)
- COOP/COEP: dotnet wasm 단일스레드 빌드면 헤더 불필요 → Netlify _headers 생략 가능 (확인 필요)
