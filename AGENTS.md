# AGENTS.md

このリポジトリで作業する AI コーディングエージェント向けのガイドです。

## プロジェクト概要

- `Resone` という小さな SwiftUI 製 iOS アプリです。
- ソースコードは `Resone/` にあります。
- Xcode プロジェクトは `Resone.xcodeproj` です。
- アプリの入口は `Resone/ResoneApp.swift` です。
- 現在のメイン UI は `Resone/ContentView.swift` から始まります。
- 画像や色などのアセットは `Resone/Assets.xcassets/` にあります。

## 開発方針

- エージェントの出力、進捗報告、最終報告はすべて日本語で行ってください。
- 変更は目的に絞り、標準的な SwiftUI の書き方に合わせてください。
- プロジェクト構成は MVVM を基本としてください。
- 画面表示とユーザー操作は View、状態管理と画面ロジックは ViewModel、データ構造やドメイン表現は Model に分けてください。
- View には複雑な判定やデータ加工を置かず、必要に応じて ViewModel に移してください。
- 小さな一時 UI 状態は View のローカル状態で扱っても構いませんが、画面の振る舞いに関わる状態は ViewModel に置いてください。
- View と ViewModel は画面ごとにフォルダを分け、同じ画面のファイルを同じ場所にまとめてください。
- 画面専用の小さな View 部品は、その画面フォルダ内の `Components/` に置いてください。
- タスクに必要な場合を除き、生成ファイルやユーザー固有の Xcode ファイルは編集しないでください。
- `*.xcuserdatad/` 配下のファイルは変更しないでください。
- アセットカタログの変更は `Resone/Assets.xcassets/` 内に収めてください。
- Xcode のプロジェクト設定は意図を持って変更し、`.pbxproj` の大きな書き換えは避けてください。

## ディレクトリ構成

新しいファイルを追加する場合は、原則として次のような構成にしてください。

```text
Resone/
  Models/
  Views/
    Home/
      HomeView.swift
      HomeViewModel.swift
      Components/
        HomeHeaderView.swift
    Settings/
      SettingsView.swift
      SettingsViewModel.swift
      Components/
  Assets.xcassets/
  ResoneApp.swift
```

- `Models/`: アプリで扱うデータ構造、ドメインモデル、値オブジェクト。
- `Views/<ScreenName>/`: 画面ごとの SwiftUI View と ViewModel。
- `Views/<ScreenName>/<ScreenName>View.swift`: 画面本体の View。
- `Views/<ScreenName>/<ScreenName>ViewModel.swift`: `ObservableObject` や `@Observable` などを使った画面状態と画面ロジック。
- `Views/<ScreenName>/Components/`: その画面だけで使う View 部品。
- 複数画面で使う共通コンポーネントが必要になった場合は、用途が明確になってから共通用フォルダを作成してください。

## ビルドとテスト

リポジトリのルートから Xcode または `xcodebuild` を使って確認します。

```sh
xcodebuild -project Resone.xcodeproj -scheme Resone -destination 'platform=iOS Simulator,name=iPhone 16' build
```

指定したシミュレータが使えない場合は、利用可能な destination を確認してください。

```sh
xcodebuild -project Resone.xcodeproj -scheme Resone -showdestinations
```

現時点では専用のテストターゲットはありません。テストを追加する場合は、適切な Xcode テストターゲットを作成し、このファイルに実行コマンドを追記してください。

## スタイル

- Swift API Design Guidelines に従ってください。
- 参照型が明確に必要な場合を除き、SwiftUI View は `struct` で作成してください。
- View の `body` が読みづらくなったら、サブ View や computed property に分割してください。
- 可能な限り、システムカラー、SF Symbols、SwiftUI の意味的なスタイルを優先してください。
- コメントは、コードだけでは意図が伝わりにくい処理や重要なプロダクト判断に限って追加してください。

## 作業完了前の確認

- Swift ソース、アセット、プロジェクト設定に影響する変更をした場合は、アプリをビルドしてください。
- 完了する前にエラーが出ていないか確認し、修正してください。
- 実行できなかったビルドやテストコマンドがあれば明記してください。
- 最終報告は簡潔にし、主に変更したファイルを含めてください。
