# プロジェクト概要
Roblox の鬼ごっこゲーム（複数人用）。Rojo 7.7 で Roblox Studio と同期している。
ラウンド制: 待機（2人そろうまで）→ 休憩カウントダウン → ラウンド（ランダムに1人が鬼、タッチで鬼が交代）→ 時間切れのときの鬼が負け、それ以外は「逃げ切り」+1。

# フォルダ構成（default.project.json の対応）
- src/server → ServerScriptService.Server（サーバー側スクリプト）
- src/client → StarterPlayer.StarterPlayerScripts.Client（クライアント側スクリプト）
- src/shared → ReplicatedStorage.Shared（共通モジュール。読み込みは `ReplicatedStorage.Shared.モジュール名`）

# ルール
- 言語は Luau。ファイル名の拡張子は、サーバースクリプトが .server.luau、クライアントスクリプトが .client.luau、モジュールが .luau
- スクリプトは src フォルダ内のファイルとして書く。Studio 側で直接編集する前提のコードは書かない
- パーツ（壁・障害物などの3Dの部品）は Studio で手作業で置くので、スクリプトからは名前やタグで参照する。必要な名前・タグ・置き方はユーザーに手順で伝える
- 作業中は rojo serve が起動している前提
- プレイスはローカルファイル tag-game.rbxl で保存する（この Mac では Team Create が使えない）。公開は「ファイル → 公開」
- 新しい絵文字は Roblox のフォントで □ になるので UI の文字に使わない
- 2人以上で動くゲームなので、Studio のテストは「テスト」タブ →「クライアントとサーバー」でプレイヤー数 2 にして確認する

# ユーザーについて
- プログラミング初心者（Java の研修を受けた程度）。説明は日本語で、1ステップずつ。
- 新しい Luau の書き方が出てきたら、Java と比べて短く説明する
- Studio の操作が必要なときは、日本語表示のメニュー名で手順を書く
