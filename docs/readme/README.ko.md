<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats 앱 아이콘">

  <h1>PodHours / PodsStats</h1>
  <h3>이어폰과 함께한 시간, 한눈에 확인하세요.</h3>
  <p>Apple 건강 내보내기 파일과 기기 내 오디오 기록을 분석해 청취 추세, 습관, 기기 스펙, 청력 안전 정보를 깔끔하게 보여줍니다.</p>

  <p>
    <a href="../BUILD.en.md"><img alt="전체 플랫폼 지원" src="https://img.shields.io/badge/플랫폼-Apple_·_Android_·_데스크톱_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours-PodsStats?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours-PodsStats/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="../../LICENSE"><img alt="비상업적 라이선스" src="https://img.shields.io/badge/라이선스-모든_상업적_이용_금지-B45309?style=flat-square"></a>
  </p>

  <p>
    <a href="../../README.md">简体中文</a> ·
    <a href="README.zh-TW.md">繁體中文</a> ·
    <a href="README.en.md">English</a> ·
    <a href="README.ja.md">日本語</a> ·
    <strong>한국어</strong> ·
    <a href="README.fr.md">Français</a> ·
    <a href="README.de.md">Deutsch</a> ·
    <a href="README.es.md">Español</a> ·
    <a href="README.pt-BR.md">Português (Brasil)</a> ·
    <a href="README.ru.md">Русский</a> ·
    <a href="README.ar.md">العربية</a>
  </p>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>웹 버전 열기</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours-PodsStats/releases/latest"><strong>다운로드</strong></a> ·
    <a href="#preview">화면 미리보기</a> ·
    <a href="#getting-started">시작하기</a> ·
    <a href="#local-dev">로컬 개발</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/workbench-hero-light.png"><img src="../images/screenshots/web/workbench-hero-light.png" width="90%" alt="PodHours Workbench"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-today-light.png"><img src="../images/screenshots/ios/ios-today-light.png" width="23%" alt="PodsStats iPhone Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-overview-light.png"><img src="../images/screenshots/ios/ios-stats-overview-light.png" width="23%" alt="PodsStats iPhone Reports"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-devices-stage-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-devices-stage-light.png"><img src="../images/screenshots/ios/ios-devices-stage-light.png" width="23%" alt="PodsStats iPhone Devices"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-profile-settings-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-profile-settings-light.png"><img src="../images/screenshots/ios/ios-profile-settings-light.png" width="23%" alt="PodsStats iPhone Settings"></picture>
  <p><sub>웹 / 데스크톱 및 네이티브 iPhone / iPhone Duo / iPad / iPod touch / Apple Watch 실기 스크린샷 · GitHub 라이트/다크 모드에 맞춰 기기 프레임 자동 전환 · 100% 로컬 분석</sub></p>
</div>

---

<h2 id="preview">건강 데이터를 불러와 청취 습관을 다각도로 분석</h2>

Apple 건강 및 Huawei·Samsung·Xiaomi·OPPO·vivo·Google 내보내기(ZIP/XML/JSON/CSV)를 지원하며 요약 추세, 24시간 리듬 레이더, 듀얼 이어폰 PK, 온디바이스 NPU/GPU/CPU AI 및 멀티 프로토콜 클라우드 AI 대화를 제공합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-overview-light.png"><img src="../images/screenshots/web/report-overview-light.png" width="48%" alt="Overview & Calendar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-habits-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-habits-light.png"><img src="../images/screenshots/web/report-habits-light.png" width="48%" alt="24h Radar & Habits"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-compare-light.png"><img src="../images/screenshots/web/report-compare-light.png" width="48%" alt="Headphone PK Showdown"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-ai-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-ai-light.png"><img src="../images/screenshots/web/report-ai-light.png" width="48%" alt="Local & Cloud AI Insights"></picture>
  <p><sub>상단: 요약 추세 & 히트맵 · 24시간 리듬 & 음량 분포 | 하단: 듀얼 이어폰 PK · 로컬 AI & 클라우드 AI 분석</sub></p>
</div>

## 청취 시간을 타임머신 척도, 24종 배지 & 공유 포스터로

누적 시간을 바이닐 앨범·장거리 비행·콘서트로 환산하고 Apple Watch 질감의 24개 컬러 성취 배지, 일별 캘린더 상세, 다비율 페르소나 포스터와 주/월/년 공개 순위표를 제공합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-fun-light.png"><img src="../images/screenshots/web/report-fun-light.png" width="48%" alt="Listening Time Machine & 24 Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/poster-share-light.png"><img src="../images/screenshots/web/poster-share-light.png" width="48%" alt="Shareable Persona Poster"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/leaderboard-light.png"><img src="../images/screenshots/web/leaderboard-light.png" width="48%" alt="Opt-in Public Leaderboard"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-sessions-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-sessions-light.png"><img src="../images/screenshots/web/report-sessions-light.png" width="48%" alt="Calendar Daily Session Drill-down"></picture>
  <p><sub>상단: 리스닝 타임머신 & 24 배지 · 다비율 공유 포스터 | 하단: 공개 순위표 · 캘린더 일별 상세 내역</sub></p>
</div>

## 13가지 Liquid Glass 테마 & 글로벌 15대 기념일 자동 스킨

시스템 연동 및 12종 라이트/다크 테마, 글래스 투명도 조절, 기본 활성화된 겨울 눈·성에·적설 효과와 크리스마스·설날·벚꽃·할로윈 등 전 세계 15대 기념일 날짜별 자동 전환을 지원합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-festival-menu-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-festival-menu-light.png"><img src="../images/screenshots/web/theme-festival-menu-light.png" width="48%" alt="13 Themes & 15 Global Festivals Menu"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-christmas-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-christmas-light.png"><img src="../images/screenshots/web/theme-christmas-light.png" width="48%" alt="Winter Frost / Christmas Eve Tree"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-sakurafest-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-sakurafest-light.png"><img src="../images/screenshots/web/theme-sakurafest-light.png" width="48%" alt="Sakura Mist / Sakura Hanami"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-spring-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-spring-light.png"><img src="../images/screenshots/web/theme-spring-light.png" width="48%" alt="Mint Ice / Lunar New Year"></picture>
  <p><sub>상단: 테마 검색 & 글로벌 15 기념일 메뉴 · 겨울 눈 / 크리스마스 트리 | 하단: 사쿠라 미스트 / 벚꽃 축제 · 민트 아이스 / 설날</sub></p>
</div>

## 1,777종 오디오 기기 도감, 이어폰 캐비닛, 룰렛 & 스펙 비교

19개 카테고리 1,777종 기기와 투명 실물 이미지 53종, 상세 스펙 110건을 수록하며 내 이어폰 캐비닛, 상황별 '오늘 뭐 끼지' 룰렛, 최대 3종 병렬 비교를 지원합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-grid-light.png"><img src="../images/screenshots/web/catalog-grid-light.png" width="48%" alt="1,777 Audio Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-detail-light.png"><img src="../images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 Spec & Cabinet"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-roulette-light.png"><img src="../images/screenshots/web/catalog-roulette-light.png" width="48%" alt="Pick Today's Pair Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-compare-light.png"><img src="../images/screenshots/web/catalog-compare-light.png" width="48%" alt="3-Model Side-by-Side Spec Compare"></picture>
  <p><sub>상단: 1,777종 기기 도감 & 필터 · Sony WH-1000XM6 상세 & 캐비닛 | 하단: '오늘 뭐 끼지' 룰렛 · 3종 플래그십 스펙 비교</sub></p>
</div>

## 내장 사운드 랩: 청력 보호부터 음향 테스트까지

별도 음원 없이 실시간 합성되는 5트랙 겨울 사운드스케이프 믹서, 360° 공간 음향 블라인드 레이더, 6k–20kHz 고주파 청력 연령 테스트, WHO 안전 예산 계산기, ANC 비교 도구를 제공합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-lab-light.png"><img src="../images/screenshots/web/tools-lab-light.png" width="48%" alt="5-Track Winter Soundscape Mixer"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-spatial-light.png"><img src="../images/screenshots/web/tools-spatial-light.png" width="48%" alt="360-Degree Spatial Blind-Test Radar"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-hearing-light.png"><img src="../images/screenshots/web/tools-hearing-light.png" width="48%" alt="High-Frequency Hearing Limit & WHO Budget"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-anc-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-anc-light.png"><img src="../images/screenshots/web/tools-anc-light.png" width="48%" alt="ANC Comparison & Live Audio Output"></picture>
  <p><sub>상단: 5트랙 겨울 사운드스케이프 · 360° 공간 음향 레이더 | 하단: 고주파 청력 테스트 & WHO 예산 · ANC 비교 & 출력 감지</sub></p>
</div>

## 탭별 앱 잠금, 노치/곡률 화면 맞춤 & 직결 업데이트 센터

원하는 탭만 선택해 잠그는 앱 잠금, 노치·펀치홀·라운드 코너 수동 조정, GitHub 직결 설치파일 다운로드(불가 시 Release 자동 이동) 업데이트 확인 및 GitHub 피드백을 지원합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-applock-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-applock-light.png"><img src="../images/screenshots/web/feature-applock-light.png" width="48%" alt="Per-Tab App Lock Scope"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-display-insets-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-display-insets-light.png"><img src="../images/screenshots/web/feature-display-insets-light.png" width="48%" alt="Liquid Glass Translucency & Display Safe Area"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-changelog-light.png"><img src="../images/screenshots/web/feature-changelog-light.png" width="48%" alt="Online Changelog & Direct Update Check"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-feedback-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-feedback-light.png"><img src="../images/screenshots/web/feature-feedback-light.png" width="48%" alt="Sanitized GitHub Issue Feedback"></picture>
  <p><sub>상단: 탭별 앱 잠금 · 투명도 & 노치 안전 프레임 | 하단: 온라인 업데이트 로그 & 직결 자동 확인 · GitHub 피드백</sub></p>
</div>

## iPhone 네이티브 앱 (PodsStats · iOS 26 Liquid Glass)

SwiftUI 네이티브 앱에도 10대 재미 기능, 멀티 프로토콜 클라우드 AI 엔드포인트 및 직결 업데이트를 모두 탑재했습니다: LED 도트 시계, 파티클 기기 스테이지, 타임머신, 24 배지, 듀얼 PK, 연간 리포트, 1,777 도감, 룰렛, 사운드 랩 4종 및 120Hz 최적화.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-settings-cloudai-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-settings-cloudai-light.png"><img src="../images/screenshots/ios/ios-settings-cloudai-light.png" width="23%" alt="PodsStats Multi-Protocol Cloud AI"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-fun-light.png"><img src="../images/screenshots/ios/ios-stats-fun-light.png" width="23%" alt="PodsStats Listening Time Machine"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-badges-light.png"><img src="../images/screenshots/ios/ios-stats-badges-light.png" width="23%" alt="PodsStats 24 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-pk-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-pk-light.png"><img src="../images/screenshots/ios/ios-stats-pk-light.png" width="23%" alt="PodsStats Headphone Battle PK"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-annual-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-annual-light.png"><img src="../images/screenshots/ios/ios-stats-annual-light.png" width="23%" alt="PodsStats Annual Report"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-catalog-directory-light.png"><img src="../images/screenshots/ios/ios-catalog-directory-light.png" width="23%" alt="PodsStats 1,777 Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-catalog-roulette-light.png"><img src="../images/screenshots/ios/ios-catalog-roulette-light.png" width="23%" alt="PodsStats Daily Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-settings-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-settings-changelog-light.png"><img src="../images/screenshots/ios/ios-settings-changelog-light.png" width="23%" alt="PodsStats Live Changelog"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-soundscape-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-soundscape-light.png"><img src="../images/screenshots/ios/ios-lab-soundscape-light.png" width="23%" alt="PodsStats 5-Track Winter Soundscape"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-spatial-light.png"><img src="../images/screenshots/ios/ios-lab-spatial-light.png" width="23%" alt="PodsStats 360 Spatial Radar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-hearing-light.png"><img src="../images/screenshots/ios/ios-lab-hearing-light.png" width="23%" alt="PodsStats Hearing Limit Test"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-who-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-who-light.png"><img src="../images/screenshots/ios/ios-lab-who-light.png" width="23%" alt="PodsStats WHO Safety Budget"></picture>
  <p><sub>상단: 클라우드 AI 설정 · 타임머신 · 24 배지 · 듀얼 PK | 중단: 연간 리포트 · 1,777 도감 · 오늘의 룰렛 · 업데이트 로그 | 하단: 겨울 믹서 · 360° 공간 · 청력 한계 · WHO 예산</sub></p>
</div>

## iPhone Duo 와이드 폴더블 대응 (펼침 가로 2단 레이아웃)

2026년형 iPhone Duo 7.8인치 펼침 와이드 화면에 맞춰 네이티브 가로 사이드바, 넓은 요약 카드 및 24종 메탈릭 배지 월을 한 화면에 쾌적하게 구성했습니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/duo/duo-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/duo/duo-today-light.png"><img src="../images/screenshots/duo/duo-today-light.png" width="48%" alt="PodsStats iPhone Duo Unfolded Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/duo/duo-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/duo/duo-stats-badges-light.png"><img src="../images/screenshots/duo/duo-stats-badges-light.png" width="48%" alt="PodsStats iPhone Duo 24 Achievement Badges"></picture>
  <p><sub>좌: iPhone Duo 펼침 가로 2단 개요 | 우: 와이드 24 배지 월 (글래시어 블루 라이트 / 스페이스 그레이 다크 프레임)</sub></p>
</div>

## iPad 네이티브 앱 (iPad Pro 13-inch · 대화면 레이아웃)

iPadOS 와이드스크린 및 멀티태스킹에 맞춰 오늘의 요약, 추세 차트, 24종 메탈릭 배지 월, 1,777 기기 도감을 넓은 그리드로 쾌적하게 표시합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-today-light.png"><img src="../images/screenshots/ipad/ipad-today-light.png" width="48%" alt="PodsStats iPad Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-stats-overview-light.png"><img src="../images/screenshots/ipad/ipad-stats-overview-light.png" width="48%" alt="PodsStats iPad Stats Overview"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-stats-badges-light.png"><img src="../images/screenshots/ipad/ipad-stats-badges-light.png" width="48%" alt="PodsStats iPad 24 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-catalog-directory-light.png"><img src="../images/screenshots/ipad/ipad-catalog-directory-light.png" width="48%" alt="PodsStats iPad 1,777 Device Directory"></picture>
  <p><sub>상단: iPad 개요 대시보드 · 통계 추세 | 하단: 24종 성취 배지 월 · 1,777 기기 도감 (실버 화이트 / 스페이스 그레이)</sub></p>
</div>

## Apple Watch 독립 워치 앱 (watchOS 26 · 손목에서 한눈에)

iPhone 동기화와 워치 단독 건강 읽기를 동시에 지원하며 오늘 착용 시간, 시간대 분포, 7일 추세, 이어폰별 비중, 기념일 테마 및 워치 페이스 컴플리케이션을 제공합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-home-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-home-light.png"><img src="../images/screenshots/watch/watch-home-light.png" width="23%" alt="PodsStats Apple Watch Home"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-today-light.png"><img src="../images/screenshots/watch/watch-today-light.png" width="23%" alt="PodsStats Apple Watch Today"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-week-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-week-light.png"><img src="../images/screenshots/watch/watch-week-light.png" width="23%" alt="PodsStats Apple Watch 7-Day Trends"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-devices-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-devices-light.png"><img src="../images/screenshots/watch/watch-devices-light.png" width="23%" alt="PodsStats Apple Watch Headphone Breakdown"></picture>
  <p><sub>왼쪽부터: 홈 & 기념일 테마 · 오늘 상세 · 7일 추세 · 이어폰 분포 (내추럴 티타늄 / 스페이스 블랙)</sub></p>
</div>

## iPod touch 클래식 전용 버전 (PodsStats Touch · iOS 15.0+)

iPod touch(7세대 · iOS 15.8) 4인치 320pt 화면과 3.5mm 유선/블루투스 오디오 라우팅을 위해 별도 제작된 경량 네이티브 클라이언트로 1,777 기기 검색과 포스터 바로 공유를 지원합니다.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/touch/touch-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/touch/touch-overview-light.png"><img src="../images/screenshots/touch/touch-overview-light.png" width="28%" alt="PodsStats iPod touch Overview"></picture>
  &nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/touch/touch-stats-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/touch/touch-stats-light.png"><img src="../images/screenshots/touch/touch-stats-light.png" width="28%" alt="PodsStats iPod touch Stats & Directory"></picture>
  <p><sub>좌: iPod touch 오늘의 요약 & 3.5mm/블루투스 감지 | 우: 누적 통계 & 1,777 기기 검색 (클래식 실버 / 스페이스 그레이)</sub></p>
</div>

---

<h2 id="getting-started">사용 환경에 맞게 시작하기</h2>

- **웹 브라우저에서 바로 사용**: [https://podhours.daipai.dev/](https://podhours.daipai.dev/) 에 접속한 뒤, iPhone「건강」앱 우측 상단 프로필 → **모든 건강 데이터 내보내기**로 저장한 `export.zip` 또는 `export.xml`을 화면에 끌어다 놓으세요.
- **클라이언트 설치**: [GitHub Releases](https://github.com/Matrtex/PodHours-PodsStats/releases/latest) 에서 기기에 맞는 패키지를 내려받을 수 있습니다(서명 안내: [빌드 및 배포 문서](../BUILD.en.md)):

| 플랫폼 | 패키지 / 경로 | 데이터 방식 및 특징 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` 또는 소스 빌드 | HealthKit '헤드폰 오디오 노출' 직접 연동·홈 위젯 지원(배포본 `.ipa`는 ad-hoc 서명이므로 재서명 필요) |
| **iPod touch (iOS 15+)** | `-ipod-touch-ios15-arm64-adhoc.ipa` 또는 소스 빌드 | 7세대 iPod touch 4인치 화면과 3.5mm 유선/블루투스 오디오를 위한 경량 네이티브 전용 빌드(`PodsStatsTouch`) |
| **Apple Watch** | iOS 빌드에 포함 | 오늘 및 최근 7일 요약 자동 동기화·워치 페이스 컴플리케이션 지원 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | 네이티브 SwiftUI 창(ad-hoc 서명)·내보내기 분석 및 로컬 모델 요약 지원 |
| **visionOS** | 소스 코드 빌드 | 네이티브 공간 컴퓨팅 창 지원 |
| **Windows** | `x86_64` (64-bit) & `x86` (32-bit) `-installer.exe` / `-portable.exe` | Electron 데스크톱 앱·로컬 파일 분석·시스템 오디오 출력 감지·사운드 랩 전체 지원 |
| **Linux** | `-linux-x86_64-portable.AppImage` | 설치 없이 바로 실행 가능한 포터블 Electron AppImage |
| **Android / Wear OS** | `arm64-v8a` (64-bit) / `armeabi-v7a` (32-bit) / `universal` APK & `.aab` (`android`, `android-lite`, `wearos`) | 스마트폰은 파일 분석 및 재생 타이머 지원, 워치는 페어링된 폰의 요약 리포트 수신 |

<details>
  <summary>Apple 네이티브 앱(PodsStats) 전용 기능 및 설명서 보기</summary>

- **네이티브 전용 UI**: iPhone / iPad / Mac(SwiftUI)에서는 '개요', '통계', '기기', '개인' 4개 탭과 LED 도트 시계, 24시간 레이더, 파티클 기기 스테이지, 걸음수·수면·운동·심박수 연계 분석, 연간 리포트, Apple Vision 기반 **기기 내 배경 누끼 편집기**를 제공합니다.
- **저전력 및 백업**: 발열과 배터리를 아끼는 '미니멀 절전 모드', 진단 로그 센터, iCloud Drive 자동 설정 백업, 앱 잠금을 지원합니다.
- **자세한 사용법**: 버튼 위치와 집계 기준 안내는 [사용 가이드](../USAGE.en.md) 를 참고하세요.

</details>

<h2 id="local-dev">로컬 실행 및 저장소 구조</h2>

| 경로 | 담당 역할 |
| --- | --- |
| `apple/PodsStats/`, `apple/PodsStatsWidgets/`, `apple/PodsStatsWatch/` | iPhone / iPad 메인 앱, 위젯, Apple Watch 컴패니언(SwiftUI) |
| `apple/PodsStatsPlatform/` | macOS 및 visionOS 네이티브 창 |
| `apple/Shared/` | Apple 전 기기 공용 Liquid Glass UI, 겨울 효과, 기기 도감, 앱 잠금 및 통계 엔진 |
| `server/web/` | 웹 워크벤치, 기기 카탈로그 리소스 및 사운드 랩(모든 파싱은 브라우저 Web Worker에서 실행) |
| `server/leaderboard.py` | 웹 정적 파일 서빙과 SQLite 공개 순위표를 담당하는 경량 Python WSGI 서버 |
| `clients/desktop/`, `clients/android/` | Electron(Windows / Linux) 데스크톱 래퍼 및 Android / Wear OS 네이티브 프로젝트 |
| `tools/`, `.github/workflows/` | Xcode 프로젝트 생성, 전체 버전 동기화 점검 및 자동 배포·정리 워크플로우 |

```bash
# 1. 로컬 웹 미리보기 실행 (http://127.0.0.1:8765)
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. 전체 플랫폼 버전 동기화, JS/Python 문법 및 리소스 검사
python tools/check_repo.py

# 3. macOS에서 Xcode 프로젝트 생성 및 열기
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

관련 문서: [사용 가이드](../USAGE.en.md) · [빌드 및 서명](../BUILD.en.md) · [서버 배포 가이드](../DEPLOYMENT.en.md) · [릴리스 노트](../../RELEASE_NOTES.md) · [로드맵](../../TODO.md) · [보안 안내](../../SECURITY.md) · [개인정보 처리방침](../PRIVACY.en.md)

## 출처 및 라이선스

| 프로젝트 / 구성 요소 | 역할 | 비고 및 라이선스 |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 원본 기반 프로젝트 | 본 저장소는 해당 프로젝트를 토대로 전면 재구성 및 전 플랫폼 확장을 진행했습니다 |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | 브라우저 내 ZIP 및 스트리밍 XML 파서 | [NOTICE](../../server/web/scripts/vendor/NOTICE) 참고 |
| `ZIPFoundation` / `llama.cpp` | Apple 기기 내 압축 해제 및 로컬 모델 추론 | [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) 참고 |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | 크로스 플랫폼 셸 및 UI 아이콘 | [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) 참고 |

본 저장소의 오리지널 코드 및 수정 사항은 [비상업적 라이선스(Non-Commercial License)](../../LICENSE)로 배포되며 **어떠한 형태의 상업적 이용도 엄격히 금지**됩니다(개인 학습·연구·비영리 목적에 한함). 각 브랜드 상표와 제품 참고 이미지의 권리는 원 제조사에 있으며, 통계 수치는 참고용으로 의료적 조언을 대체하지 않습니다.

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours-PodsStats&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date" alt="Matrtex/PodHours-PodsStats Star 추이">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours-PodsStats/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours-PodsStats" alt="PodHours 기여자">
  </a>
</p>
