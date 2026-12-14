<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats アプリアイコン">

  <h1>PodHours / PodsStats</h1>
  <h3>ヘッドフォンと過ごした時間、ひと目でわかる。</h3>
  <p>Apple ヘルスケアの書き出しデータと端末内の聴取記録を解析し、視聴トレンド・習慣・デバイス情報・音量安全度を可視化。</p>

  <p>
    <a href="../BUILD.en.md"><img alt="対応プラットフォーム" src="https://img.shields.io/badge/対応環境-Apple_·_Android_·_デスクトップ_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours-PodsStats?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours-PodsStats/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="../../LICENSE"><img alt="非商用ライセンス" src="https://img.shields.io/badge/ライセンス-商用利用一切禁止-B45309?style=flat-square"></a>
  </p>

  <p>
    <a href="../../README.md">简体中文</a> ·
    <a href="README.zh-TW.md">繁體中文</a> ·
    <a href="README.en.md">English</a> ·
    <strong>日本語</strong> ·
    <a href="README.ko.md">한국어</a> ·
    <a href="README.fr.md">Français</a> ·
    <a href="README.de.md">Deutsch</a> ·
    <a href="README.es.md">Español</a> ·
    <a href="README.pt-BR.md">Português (Brasil)</a> ·
    <a href="README.ru.md">Русский</a> ·
    <a href="README.ar.md">العربية</a>
  </p>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>Web 版を開く</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours-PodsStats/releases/latest"><strong>ダウンロード</strong></a> ·
    <a href="#preview">画面プレビュー</a> ·
    <a href="#getting-started">使い方と入手</a> ·
    <a href="#local-dev">ローカル開発</a>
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
  <p><sub>Web・デスクトップ＆ネイティブ iPhone / iPhone Duo / iPad / iPod touch / Apple Watch 実機スクリーンショット・GitHub のライト／ダーク切替に完全連動・生データは端末内のみで解析</sub></p>
</div>

---

<h2 id="preview">ヘルスケアデータを取り込み、リスニング習慣を多角的に可視化</h2>

Apple ヘルスケアや Huawei・Samsung・Xiaomi・OPPO・vivo・Google のエクスポート（ZIP/XML/JSON/CSV）に対応。トレンド推移、24 時間リズム、イヤホン対決 PK、端末内 NPU/GPU/CPU AI＆マルチプロトコルクラウド AI チャット分析を数秒で表示します。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-overview-light.png"><img src="../images/screenshots/web/report-overview-light.png" width="48%" alt="Overview & Calendar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-habits-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-habits-light.png"><img src="../images/screenshots/web/report-habits-light.png" width="48%" alt="24h Radar & Habits"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-compare-light.png"><img src="../images/screenshots/web/report-compare-light.png" width="48%" alt="Headphone PK Showdown"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-ai-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-ai-light.png"><img src="../images/screenshots/web/report-ai-light.png" width="48%" alt="Local & Cloud AI Insights"></picture>
  <p><sub>上：概要トレンド＆ヒートマップ・24 時間リズムと音量分布 ｜ 下：イヤホン対決 PK・ローカル AI＆マルチプロトコルクラウド AI</sub></p>
</div>

## 再生時間をタイムマシン換算・24 種バッジ・共有ポスターに

累計時間をアナログ盤や国際線フライトに換算し、Apple Watch 質感の 24 種類フルカラー実績バッジを解除。日別履歴ドリルダウン、複数比率のペルソナ共有ポスター、任意参加の週・月・年ランキングを備えています。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-fun-light.png"><img src="../images/screenshots/web/report-fun-light.png" width="48%" alt="Listening Time Machine & 24 Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/poster-share-light.png"><img src="../images/screenshots/web/poster-share-light.png" width="48%" alt="Shareable Persona Poster"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/leaderboard-light.png"><img src="../images/screenshots/web/leaderboard-light.png" width="48%" alt="Opt-in Public Leaderboard"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-sessions-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-sessions-light.png"><img src="../images/screenshots/web/report-sessions-light.png" width="48%" alt="Calendar Daily Session Drill-down"></picture>
  <p><sub>上：リスニングタイムマシン＆24 バッジ・複数比率シェアポスター ｜ 下：公開ランキング・カレンダー日別明細</sub></p>
</div>

## 13 種の Liquid Glass テーマと世界 15 大イベント自動スキン

ライト／ダーク 13 種のグラステーマ、透過度調整スライダー、標準有効の冬エフェクト（雪・氷結・積雪）に加え、クリスマス・春節・桜花見・ハロウィンなど世界 15 の祝祭テーマを日付で自動切替できます。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-festival-menu-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-festival-menu-light.png"><img src="../images/screenshots/web/theme-festival-menu-light.png" width="48%" alt="13 Themes & 15 Global Festivals Menu"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-christmas-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-christmas-light.png"><img src="../images/screenshots/web/theme-christmas-light.png" width="48%" alt="Winter Frost / Christmas Eve Tree"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-sakurafest-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-sakurafest-light.png"><img src="../images/screenshots/web/theme-sakurafest-light.png" width="48%" alt="Sakura Mist / Sakura Hanami"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-spring-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-spring-light.png"><img src="../images/screenshots/web/theme-spring-light.png" width="48%" alt="Mint Ice / Lunar New Year"></picture>
  <p><sub>上：テーマ検索＆世界 15 祝祭メニュー・冬雪／クリスマスツリー ｜ 下：桜ミスト／夜桜花見・ミント氷／春節ランタン</sub></p>
</div>

## 1,777 機種オーディオ図鑑、イヤホン棚、抽選ルーレット＆スペック比較

19 カテゴリ・1,777 機種と透過実機画像 53 点・詳細スペック 110 件を収録。お気に入り棚管理、シーン別「今日の一本」抽選ルーレット、最大 3 機種の並列スペック比較に対応。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-grid-light.png"><img src="../images/screenshots/web/catalog-grid-light.png" width="48%" alt="1,777 Audio Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-detail-light.png"><img src="../images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 Spec & Cabinet"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-roulette-light.png"><img src="../images/screenshots/web/catalog-roulette-light.png" width="48%" alt="Pick Today's Pair Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-compare-light.png"><img src="../images/screenshots/web/catalog-compare-light.png" width="48%" alt="3-Model Side-by-Side Spec Compare"></picture>
  <p><sub>上：1,777 機種図鑑＆絞り込み・Sony WH-1000XM6 詳細＆イヤホン棚 ｜ 下：「今日の一本」抽選・3 機種並列スペック比較</sub></p>
</div>

## 持ち歩けるサウンドラボ：聴覚チェックと WHO 聴力保護

音声ファイル不要のリアルタイム波形合成により、5 トラック冬景色ミキサー、360° 空間サウンド盲テスト、6k–20kHz 高周波聴力年齢チェック、WHO 安全予算計算機、ノイキャン／装着チェックを搭載。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-lab-light.png"><img src="../images/screenshots/web/tools-lab-light.png" width="48%" alt="5-Track Winter Soundscape Mixer"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-spatial-light.png"><img src="../images/screenshots/web/tools-spatial-light.png" width="48%" alt="360-Degree Spatial Blind-Test Radar"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-hearing-light.png"><img src="../images/screenshots/web/tools-hearing-light.png" width="48%" alt="High-Frequency Hearing Limit & WHO Budget"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-anc-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-anc-light.png"><img src="../images/screenshots/web/tools-anc-light.png" width="48%" alt="ANC Comparison & Live Audio Output"></picture>
  <p><sub>上：5 トラック冬音景ミキサー・360° 空間レーダー ｜ 下：高周波聴力チェック＆WHO 安全予算・ノイキャン評価</sub></p>
</div>

## タブ別アプリロック、ノッチ／角丸調整＆直結アップデートセンター

保護対象をタブ単位で選べるアプリロック、ノッチ・角丸の自動＋手動調整、GitHub 直結ダウンロード（接続不可時は Release へ自動フォールバック）対応の更新チェック＆GitHub フィードバックを備えます。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-applock-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-applock-light.png"><img src="../images/screenshots/web/feature-applock-light.png" width="48%" alt="Per-Tab App Lock Scope"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-display-insets-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-display-insets-light.png"><img src="../images/screenshots/web/feature-display-insets-light.png" width="48%" alt="Liquid Glass Translucency & Display Safe Area"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-changelog-light.png"><img src="../images/screenshots/web/feature-changelog-light.png" width="48%" alt="Online Changelog & Direct Update Check"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-feedback-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-feedback-light.png"><img src="../images/screenshots/web/feature-feedback-light.png" width="48%" alt="Sanitized GitHub Issue Feedback"></picture>
  <p><sub>上：タブ別アプリロック・透過度＆ノッチ安全枠プレビュー ｜ 下：オンライン更新履歴＆直結アップデート・GitHub フィードバック</sub></p>
</div>

## iPhone ネイティブアプリ（PodsStats · iOS 26 Liquid Glass）

SwiftUI ネイティブ版にも Web の全 10 大機能、マルチプロトコルクラウド AI 設定、直結アップデートを完全搭載。LED ドット時計、星環ステージ、タイムマシン、24 バッジ、イヤホン PK、年次レポート、図鑑＆抽選、サウンドラボ 4 種、120 Hz 最適化をネイティブ体験で。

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
  <p><sub>上：クラウド AI 設定・タイムマシン・24 バッジ・イヤホン PK ｜ 中：年次レポート・1,777 図鑑・今日の一本・更新履歴 ｜ 下：冬音景ミキサー・360° 空間・聴力限界・WHO 予算</sub></p>
</div>

## iPhone Duo ワイド折りたたみ対応（展開時 2 ペイン横画面）

2026 年モデル iPhone Duo の 7.8 インチ展開ワイド画面に最適化。横画面サイドバーとワイド概要カード、24 種のフルカラー実績バッジウォールを余すことなく表示します。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/duo/duo-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/duo/duo-today-light.png"><img src="../images/screenshots/duo/duo-today-light.png" width="48%" alt="PodsStats iPhone Duo Unfolded Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/duo/duo-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/duo/duo-stats-badges-light.png"><img src="../images/screenshots/duo/duo-stats-badges-light.png" width="48%" alt="PodsStats iPhone Duo 24 Achievement Badges"></picture>
  <p><sub>左：iPhone Duo 展開時 2 ペイン概要 ｜ 右：ワイド 24 バッジウォール（ライト＝氷河ブルー／ダーク＝スペースグレイ）</sub></p>
</div>

## iPad ネイティブアプリ（iPad Pro 13-inch · 大画面レイアウト）

iPadOS の大画面と Split View 向けに最適化。ワイドグリッドで概要カード、統計グラフ、24 種バッジウォール、1,777 機種図鑑を快適に閲覧できます。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-today-light.png"><img src="../images/screenshots/ipad/ipad-today-light.png" width="48%" alt="PodsStats iPad Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-stats-overview-light.png"><img src="../images/screenshots/ipad/ipad-stats-overview-light.png" width="48%" alt="PodsStats iPad Stats Overview"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-stats-badges-light.png"><img src="../images/screenshots/ipad/ipad-stats-badges-light.png" width="48%" alt="PodsStats iPad 24 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-catalog-directory-light.png"><img src="../images/screenshots/ipad/ipad-catalog-directory-light.png" width="48%" alt="PodsStats iPad 1,777 Device Directory"></picture>
  <p><sub>上：iPad 概要ダッシュボード・統計トレンド ｜ 下：24 種バッジウォール・1,777 機種図鑑（ライト＝シルバー／ダーク＝スペースグレイ）</sub></p>
</div>

## Apple Watch 独立アプリ（watchOS 26 · 手首で即確認）

iPhone 連携と Watch 単体ヘルスケア読み取りに両対応。今日の装着時間、時間帯別グラフ、7 日間トレンド、イヤホン別集計、祝祭テーマ＆コンプリケーションを備えます。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-home-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-home-light.png"><img src="../images/screenshots/watch/watch-home-light.png" width="23%" alt="PodsStats Apple Watch Home"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-today-light.png"><img src="../images/screenshots/watch/watch-today-light.png" width="23%" alt="PodsStats Apple Watch Today"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-week-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-week-light.png"><img src="../images/screenshots/watch/watch-week-light.png" width="23%" alt="PodsStats Apple Watch 7-Day Trends"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-devices-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-devices-light.png"><img src="../images/screenshots/watch/watch-devices-light.png" width="23%" alt="PodsStats Apple Watch Headphone Breakdown"></picture>
  <p><sub>左から：ホーム＆祝祭テーマ・今日の詳細・7 日間トレンド・イヤホン内訳（ライト＝チタニウム／ダーク＝スペースブラック）</sub></p>
</div>

## iPod touch クラシック専用版（PodsStats Touch · iOS 15.0+）

iPod touch（第 7 世代・iOS 15.8）の 4 インチ画面・3.5mm 有線／Bluetooth 音声出力検知向けに軽量設計された独立ターゲット。7 日トレンド、1,777 機種検索、ポスター直接共有に対応。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/touch/touch-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/touch/touch-overview-light.png"><img src="../images/screenshots/touch/touch-overview-light.png" width="28%" alt="PodsStats iPod touch Overview"></picture>
  &nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/touch/touch-stats-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/touch/touch-stats-light.png"><img src="../images/screenshots/touch/touch-stats-light.png" width="28%" alt="PodsStats iPod touch Stats & Directory"></picture>
  <p><sub>左：今日の概要＆3.5mm／Bluetooth 出力 ｜ 右：累計統計＆1,777 機種検索（ライト＝シルバー／ダーク＝スペースグレイ）</sub></p>
</div>

---

<h2 id="getting-started">環境に合わせた利用方法</h2>

- **ブラウザですぐ使う**：[https://podhours.daipai.dev/](https://podhours.daipai.dev/) を開き、iPhone「ヘルスケア」App 右上のプロフィールアイコン →「すべてのヘルスケアデータを書き出す」で保存した `export.zip` / `export.xml` をドロップしてください。
- **各 OS 版の入手**：[GitHub Releases](https://github.com/Matrtex/PodHours-PodsStats/releases/latest) からインストールパッケージを取得できます（署名の詳細は [ビルド・リリース手順](../BUILD.en.md) を参照）：

| プラットフォーム | パッケージ / 入口 | データソースと主な特徴 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` またはソースビルド | ヘルスケア「ヘッドフォン音量」を直接読み取り・ホームウィジェット対応（配布 `.ipa` は ad-hoc 署名のため要再署名） |
| **iPod touch (iOS 15+)** | `-ipod-touch-ios15-arm64-adhoc.ipa` またはソースビルド | 第 7 世代 iPod touch の 4 インチ画面と 3.5mm 有線／Bluetooth 向けに最適化した独立軽量ネイティブ版（`PodsStatsTouch`） |
| **Apple Watch** | iOS 版に同梱 | 本日・直近 7 日間のサマリーを自動同期、文字盤コンプリケーション対応 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | SwiftUI ネイティブウィンドウ（ad-hoc 署名）・書き出しファイル解析＆ローカルモデル要約対応 |
| **visionOS** | ソースからビルド | 空間ウィンドウ向けネイティブ体験 |
| **Windows** | `x86_64` (64-bit) & `x86` (32-bit) `-installer.exe` / `-portable.exe` | Electron デスクトップ版・書き出しデータ解析・システム音声デバイス検出・全ラボ機能搭載 |
| **Linux** | `-linux-x86_64-portable.AppImage` | インストール不要のポータブル Electron AppImage |
| **Android / Wear OS** | `arm64-v8a` (64-bit) / `armeabi-v7a` (32-bit) / `universal` APK & `.aab` (`android`, `android-lite`, `wearos`) | スマホ版は書き出し解析と再生時間計測、ウォッチ版はペアリング端末からの要約受信に対応 |

<details>
  <summary>Apple ネイティブ版（PodsStats）独自機能とガイドを見る</summary>

- **ネイティブならではの体験**：iPhone / iPad / Mac 版（SwiftUI）には「概要」「統計」「デバイス」「個人」の 4 タブに加え、LED ドットマトリクス時計、24 時間レーダー、パーティクルステージ、歩数・睡眠・ワークアウト・心拍数との相関分析、年間サマリー、Apple Vision を用いた**端末内デバイス切り抜きエディター**を備えています。
- **省電力＆安心設計**：発熱を抑える「ミニマル省電力モード」、診断ログビューア、iCloud Drive 自動設定バックアップ、アプリロックを搭載。
- **詳しい操作解説**：ボタンの位置や集計ロジックの詳細は [使用ガイド](../USAGE.en.md) をご覧ください。

</details>

<h2 id="local-dev">ローカル実行とディレクトリ構成</h2>

| パス | 役割 |
| --- | --- |
| `apple/PodsStats/`, `apple/PodsStatsWidgets/`, `apple/PodsStatsWatch/` | iPhone / iPad アプリ本体、ウィジェット、Apple Watch コンパニオン（SwiftUI） |
| `apple/PodsStatsPlatform/` | macOS・visionOS ネイティブウィンドウ |
| `apple/Shared/` | Apple 全プラットフォーム共通の Liquid Glass・冬エフェクト・カタログ・ロック・集計エンジン |
| `server/web/` | Web ワークベンチ、カタログ資源、ラボツール（全解析はブラウザ Web Worker 内で完結） |
| `server/leaderboard.py` | 静的配信と SQLite ランキングを兼ねる軽量 Python WSGI サーバー |
| `clients/desktop/`, `clients/android/` | Electron（Windows / Linux）ラッパーと Android / Wear OS ネイティブプロジェクト |
| `tools/`, `.github/workflows/` | Xcode プロジェクト生成、全プラットフォーム版数検査、自動リリース／クリーンアップ |

```bash
# 1. ローカル Web プレビューを起動（http://127.0.0.1:8765）
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. 全プラットフォームのバージョン同期・JS/Python 構文・リソース検査
python tools/check_repo.py

# 3. macOS 上で Xcode プロジェクトを生成して開く
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

関連ドキュメント：[使用ガイド](../USAGE.en.md) · [ビルドと署名](../BUILD.en.md) · [サーバー配置](../DEPLOYMENT.en.md) · [更新履歴](../../RELEASE_NOTES.md) · [ロードマップ](../../TODO.md) · [セキュリティ](../../SECURITY.md) · [プライバシー声明](../PRIVACY.en.md)

## クレジットとライセンス

| プロジェクト / コンポーネント | 用途 | 備考・ライセンス |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 開発元プロジェクト | 本リポジトリは同プロジェクトを基盤に全面刷新・多環境展開したものです |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | ブラウザ内 ZIP / ストリーミング XML 解析 | [NOTICE](../../server/web/scripts/vendor/NOTICE) を参照 |
| `ZIPFoundation` / `llama.cpp` | Apple 端での解凍処理とローカル推論 | [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) を参照 |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | デスクトップ・Android 基盤とアイコン | [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) を参照 |

オリジナルコードおよび改変部分は [非商用ライセンス（Non-Commercial License）](../../LICENSE) のもとで公開されており、**いかなる形態の商用利用も一切禁止**されています（個人の学習・研究・非営利利用のみ許可）。各社の商標および製品外観参考画像の権利は各メーカーに帰属します。集計データは参考情報であり、医療上の診断を目的とするものではありません。

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours-PodsStats&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date" alt="Matrtex/PodHours-PodsStats Star 推移">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours-PodsStats/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours-PodsStats" alt="PodHours コントリビューター">
  </a>
</p>
