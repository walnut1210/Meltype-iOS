# Meltype for iOS

PC 版（Windows / Mac / Linux）および Android 版と同じ C# の本体（[`yksr-melt/Meltype`](https://github.com/yksr-melt/Meltype) の `Meltype.Core`）を NativeAOT で組み込み、ローマ字入力での日英自動判別・ライブ変換を行う iOS / iPadOS カスタムキーボード（Keyboard Extension）です。

## できること（本家準拠）

- **配列**：日本語 QWERTY（日英自動判別 + `ー` `、` `。` 専用キー）、英字 QWERTY、数字・記号（2 ページ）
- **モード切替・文節調整**：
  - `あa` キーまたは空白キーの上下スワイプで日本語 ⇔ 英数を切替
  - 空白キーの長押し ＋ 左右ドラッグでカーソル移動／変換中の文節区切りを伸縮
- **変換・候補バー**：候補バーからの予測・変換候補タップ確定、非同期変換通知（`meltype_set_conversion_ready`）対応
- **入力欄の保護**：パスワード欄・メール欄・数値欄の自動判別（`ImeTrait`）とパススルー入力（パスワード欄では学習・絵文字履歴の記録を行いません）
- **設定・ユーザー辞書**：コンテナアプリからライブ変換・全角スペース・触覚フィードバックの設定変更、および PC 版・Android 版と共通形式の `userdict.txt` 編集（ローマ字読み自動ひらがな変換対応）
- **キーボードテーマ**：キーボード上部の筆アイコンから背景（システム・単色・グラデーション・写真）、キー色、透明度、文字色、角丸を変更。テーマ設定と背景写真はキーボード拡張自身の領域に保存し、App Groupsをテーマ設定の保存には使用しません。
- **通信なし**：ネットワーク通信は一切行わず、すべてのデータ（`config.json`・`userdict.txt`・学習データ）を端末内（App Groups コンテナまたは Extension 領域）にのみ保存します

> 12 キー（フリック）配列および Zenzai（LLM 変換）は対象外です。

## ディレクトリ構成

- `vendor/Meltype/`：本家 `yksr-melt/Meltype`（Git Submodule：`Meltype.Core`・`Meltype.Core.CApi`・辞書・Mozc 設定）
- `MeltypeCoreKit/`：Core C ABI ブリッジ・JSON プロトコル・`UITextDocumentProxy` アダプタ・キー配列・単体/結合テスト
- `MeltypeApp/`：セットアップ案内・設定・ユーザー辞書編集を行うコンテナアプリ（SwiftUI）
- `MeltypeKeyboard/`：`UIInputViewController` ベースのカスタムキーボード拡張
- `mozc/`：`mozc.data` を `mmap` で読み込むインプロセス Mozc C ブリッジ（`meltype_mozc_ios.cc`）
- `tools/`：NativeAOT XCFramework（`build-meltype-native.sh`）および Mozc（`build-mozc-ios.sh`）のビルドスクリプト

## クローンと本家追従

```bash
# サブモジュールを含めてクローン
git clone --recursive https://github.com/shiromenya/Meltype-iOS.git

# すでにクローン済みの場合はサブモジュールを初期化
git submodule update --init --recursive

# 本家 Meltype の最新 main（変換エンジン改善・辞書更新など）を取り込む
git submodule update --remote vendor/Meltype
```

## ビルドとテスト（macOS + Xcode 16+ + .NET 10 SDK）

### 1. Swift 単体テスト ＋ 実 NativeAOT Core 結合テスト

```bash
bash tools/build-meltype-native.sh --host
MELTYPE_NATIVE_LIB="$(pwd)/build/host-osx-arm64/MeltypeNative.dylib" \
  swift test --package-path MeltypeCoreKit
```

### 2. iOS シミュレータ / 実機向けビルド

```bash
# 1. Meltype.Core.CApi を ios-arm64 / iossimulator-arm64 向けにビルドして XCFramework 化
bash tools/build-meltype-native.sh --ios

# 2. Xcode プロジェクトを生成 (brew install xcodegen)
xcodegen generate

# 3. シミュレータ向けにビルド検証
xcodebuild -project Meltype.xcodeproj \
  -scheme MeltypeApp \
  -sdk iphonesimulator \
  -configuration Release \
  CODE_SIGNING_ALLOWED=NO \
  build
```

### 3. ローカル Mozc（漢字変換）同梱ビルド

```bash
# 1. mozc.data と libMeltypeMozc.a を MozcResources/ に生成
BAZEL=/path/to/bazelisk bash tools/build-mozc-ios.sh

# 2. Mozc 同梱用の XcodeGen 定義でプロジェクトを生成
xcodegen generate --spec project.mozc.yml
```

### 4. 実機テスト（未署名 `.ipa`）

GitHub Actions（`iOS build & test`）は標準で Mozc をビルドし、Artifact `meltype-ios-preview` に実機向け未署名 `.ipa`（`Meltype-ios-mozc-unsigned.ipa`）を含めます。Xcode または Sideloadly / AltStore 等で自分の開発用証明書（Apple ID）で再署名すると iPhone / iPad 実機へインストールして動作確認できます。

## GitHub Releases（IPA の自動公開）

`main` への push で GitHub Actions がテストと iOS ビルドを実行し、成功後に `build-<実行番号>` というタグの自動プレリリースを作成して、以下のファイルを添付します。正式版を公開したい場合は、`v1.0.0` などのバージョンタグを push してください。

- `Meltype-ios-mozc-unsigned.ipa`：Mozc 同梱・実機向け未署名 IPA
- `MeltypeApp-iphonesimulator.zip`：iOS Simulator 向けアプリ（Mozc は実機向け IPA に同梱）

通常の `main` への push だけで自動プレリリースが作成されるため、毎回タグを作る必要はありません。正式版は次のようにバージョンタグを push します。

```bash
git checkout main
git pull origin main
git tag v1.0.0
git push origin v1.0.0
```

Actions の `iOS build & test` が成功すると、`main` のビルドは `build-<実行番号>` のプレリリース、`v*` タグのビルドは正式版として Releases ページに公開されます。Mozc は通常の GitHub Actions 実行でも標準でビルドされます。

> **注意:** IPA は未署名です。GitHub Releases からダウンロードできても、そのまま iPhone にインストールできるわけではありません。実機で使うには別途、有効な署名が必要です。

## ライセンス

GPL-3.0-or-later（詳細は [LICENSE](LICENSE) を参照）
