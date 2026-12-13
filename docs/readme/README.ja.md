<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats アプリアイコン">

  <h1>PodHours / PodsStats</h1>
  <h3>ヘッドフォンと過ごした時間、ひと目でわかる。</h3>
  <p>Apple ヘルスケアの書き出しデータと端末内の聴取記録を解析し、視聴トレンド・習慣・デバイス情報・音量安全度を可視化。</p>

  <p>
    <a href="../BUILD.en.md"><img alt="対応プラットフォーム" src="https://img.shields.io/badge/対応環境-Apple_·_Android_·_デスクトップ_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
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
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>ダウンロード</strong></a> ·
    <a href="#preview">画面プレビュー</a> ·
    <a href="#getting-started">使い方と入手</a> ·
    <a href="#local-dev">ローカル開発</a>
  </p>

  <br>

  <a href="../images/screenshots/web/workbench-hero.png">
    <img src="../images/screenshots/web/workbench-hero.png" width="90%" alt="PodHours Web 版・デスクトップ版のワークスペース画面">
  </a>
  <p><sub>Web 版・デスクトップ版（Windows / Linux クライアント共通 UI）の実機スクリーンショット · 元のヘルスケアデータはすべてローカルで処理され、サーバーへ送信されません</sub></p>
</div>

---

<h2 id="preview">ヘルスケアデータをドロップするだけで、数秒で詳細レポートへ</h2>

iPhone の「ヘルスケア」から書き出した `export.zip` または `export.xml` をウィンドウにドラッグ＆ドロップするだけで、総聴取時間・日次推移・ヒートマップカレンダー・直近の履歴を即座に集計します。手元にデータがない場合でも、ボタン一つで **180 日間のサンプルレポート** を体験できます。

<div align="center">
  <a href="../images/screenshots/web/report-overview.png"><img src="../images/screenshots/web/report-overview.png" width="48%" alt="PodHours サマリーレポート・トレンドグラフ・聴取カレンダー"></a>
  &nbsp;
  <a href="../images/screenshots/web/report-fun.png"><img src="../images/screenshots/web/report-fun.png" width="48%" alt="リスニングタイムマシン・12個の実績バッジ・ヘッドフォン対決"></a>
  <p><sub>左：概要指標・波形トレンド・カレンダー（極光ホワイト） · 右：タイムマシン・実績バッジ・機種別対決（ミッドナイトシー）</sub></p>
</div>

## 13 種類のグラステーマ、ポスター共有、公開ランキング

OS 連動に加え 12 種類のライト／ダーク Liquid Glass テーマを用意し、舞い落ちる雪・積雪・氷のひび割れエフェクトも自在に切り替え可能。リスニング傾向をポスター画像として書き出したり、任意のニックネームで週・月・年別のランキングへ参加したりできます。

<div align="center">
  <a href="../images/screenshots/web/poster-share.png"><img src="../images/screenshots/web/poster-share.png" width="48%" alt="PodHours リスニングタイプ共有ポスター生成ダイアログ"></a>
  &nbsp;
  <a href="../images/screenshots/web/leaderboard.png"><img src="../images/screenshots/web/leaderboard.png" width="48%" alt="PodHours 週間・月間・年間ランキングボード"></a>
  <p><sub>左：マルチ比率のリスニングポスター生成（ダスクインディゴ） · 右：週間／月間／年間公開ランキング（フォレストモス）</sub></p>
</div>

## 1,777 機種のオーディオ図鑑とサウンドラボ

有線・ワイヤレス・スピーカーなど **19 カテゴリ・1,777 機種**を収録。**53 点**の透過実機画像、**110 機種**の詳細解説＆音響スペック、**39 本**のシリーズ仕様データを搭載し、「マイイヤホン棚」でお気に入り管理も行えます。さらに 360° 空間音響ブラインドテスト、可聴高周波チェック、イヤーチップ密閉確認、Web Audio による冬の環境音ミキサーを内蔵しています。

<div align="center">
  <a href="../images/screenshots/web/catalog-grid.png"><img src="../images/screenshots/web/catalog-grid.png" width="48%" alt="PodHours 1,777 機種カタログと絞り込み画面"></a>
  &nbsp;
  <a href="../images/screenshots/web/catalog-detail.png"><img src="../images/screenshots/web/catalog-detail.png" width="48%" alt="Sony WH-1000XM6 詳細紹介とスペックカード"></a>
  <br><br>
  <a href="../images/screenshots/web/tools-lab.png"><img src="../images/screenshots/web/tools-lab.png" width="48%" alt="Web Audio 集中ホワイトノイズ・冬の環境音ミキサー"></a>
  &nbsp;
  <a href="../images/screenshots/web/tools-spatial.png"><img src="../images/screenshots/web/tools-spatial.png" width="48%" alt="360° 空間音場ブラインドテストレーダー"></a>
  <p><sub>上：オーディオ図鑑（グレイシャーアイス）＆機種詳細モーダル · 下：冬のサウンドスケープミキサー（グレイシャーブルー）＆ 360° 空間レーダー（アンバーサンセット）</sub></p>
</div>

> **スクリーンショットに関する補足**：本ページの画像はすべて実際の Web 版／デスクトップ版の動作画面を撮影し、最新の MacBook Pro（スペースブラック）ハードウェアフレームに収めたものです。未収録の Apple ネイティブ版や Wear OS 画面を Web 画像で代用することはありません。

---

<h2 id="getting-started">環境に合わせた利用方法</h2>

- **ブラウザですぐ使う**：[https://podhours.daipai.dev/](https://podhours.daipai.dev/) を開き、iPhone「ヘルスケア」App 右上のプロフィールアイコン →「すべてのヘルスケアデータを書き出す」で保存した `export.zip` / `export.xml` をドロップしてください。
- **各 OS 版の入手**：[GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) からインストールパッケージを取得できます（署名の詳細は [ビルド・リリース手順](../BUILD.en.md) を参照）：

| プラットフォーム | パッケージ / 入口 | データソースと主な特徴 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` またはソースビルド | ヘルスケア「ヘッドフォン音量」を直接読み取り・ホームウィジェット対応（配布 `.ipa` は ad-hoc 署名のため要再署名） |
| **Apple Watch** | iOS 版に同梱 | 本日・直近 7 日間のサマリーを自動同期、文字盤コンプリケーション対応 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | SwiftUI ネイティブウィンドウ（ad-hoc 署名）・書き出しファイル解析＆ローカルモデル要約対応 |
| **visionOS** | ソースからビルド | 空間ウィンドウ向けネイティブ体験 |
| **Windows** | `-installer.exe` / `-portable.exe` | Electron デスクトップ版・書き出しデータ解析・システム音声デバイス検出・全ラボ機能搭載 |
| **Linux** | `-linux-x86_64-portable.AppImage` | インストール不要のポータブル Electron AppImage |
| **Android / Wear OS** | `android` / `wearos` `-universal-release.apk` | スマホ版は書き出し解析と再生時間計測、ウォッチ版はペアリング端末からの要約受信に対応 |

<details>
  <summary>Apple ネイティブ版（PodsStats）独自機能とガイドを見る</summary>

- **ネイティブならではの体験**：iPhone / iPad / Mac 版（SwiftUI）には「今日」「統計」「デバイス」「個人」の 4 タブに加え、LED ドットマトリクス時計、24 時間レーダー、パーティクルステージ、歩数・睡眠・ワークアウト・心拍数との相関分析、年間サマリー、Apple Vision を用いた**端末内デバイス切り抜きエディター**を備えています。
- **省電力＆安心設計**：発熱を抑える「ミニマル省電力モード」、診断ログビューア、iCloud Drive 自動設定バックアップ、アプリロックを搭載。
- **詳しい操作解説**：ボタンの位置や集計ロジックの詳細は [使用ガイド](../USAGE.en.md) をご覧ください。

</details>

<h2 id="local-dev">ローカル実行とディレクトリ構成</h2>

| パス | 役割 |
| --- | --- |
| `PodsStats/`, `PodsStatsWidgets/`, `PodsStatsWatch/` | iPhone / iPad アプリ本体、ウィジェット、Apple Watch コンパニオン（SwiftUI） |
| `PodsStatsPlatform/` | macOS・visionOS ネイティブウィンドウ |
| `Shared/` | Apple 全プラットフォーム共通の Liquid Glass・冬エフェクト・カタログ・ロック・集計エンジン |
| `server/web/` | Web ワークベンチ、カタログ資源、ラボツール（全解析はブラウザ Web Worker 内で完結） |
| `server/leaderboard.py` | 静的配信と SQLite ランキングを兼ねる軽量 Python WSGI サーバー |
| `desktop/`, `android/` | Electron（Windows / Linux）ラッパーと Android / Wear OS ネイティブプロジェクト |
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

関連ドキュメント：[使用ガイド](../USAGE.en.md) · [ビルドと署名](../BUILD.en.md) · [サーバー配置](../DEPLOYMENT.en.md) · [更新履歴](../../RELEASE_NOTES.md) · [ロードマップ](../../TODO.md) · [セキュリティ](../../SECURITY.md)

## クレジットとライセンス

| プロジェクト / コンポーネント | 用途 | 備考・ライセンス |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 開発元プロジェクト | 本リポジトリは同プロジェクトを基盤に全面刷新・多環境展開したものです |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | ブラウザ内 ZIP / ストリーミング XML 解析 | [NOTICE](../../server/web/vendor/NOTICE) を参照 |
| `ZIPFoundation` / `llama.cpp` | Apple 端での解凍処理とローカル推論 | [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) を参照 |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | デスクトップ・Android 基盤とアイコン | [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) を参照 |

オリジナルコードおよび改変部分は [非商用ライセンス（Non-Commercial License）](../../LICENSE) のもとで公開されており、**いかなる形態の商用利用も一切禁止**されています（個人の学習・研究・非営利利用のみ許可）。各社の商標および製品外観参考画像の権利は各メーカーに帰属します。集計データは参考情報であり、医療上の診断を目的とするものではありません。

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star 推移">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="PodHours コントリビューター">
  </a>
</p>
