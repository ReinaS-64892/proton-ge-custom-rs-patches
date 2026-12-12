# RS Patches のビルドとリリース

3 系統は同じ GE-Proton リリースと DXVK サブモジュールのコミットを使います。各ブランチの `patches/dxvk/rs-variant` が組み込む機能を指定します。

| Proton ブランチ | DXVK の機能 | リリースタグの例 |
| --- | --- | --- |
| `dfr` | 動的フォビエイテッドレンダリングと設定 IPC | `GE-Proton11-17-DFR-1` |
| `quad-subdivision` | Quad subdivision | `GE-Proton11-17-QUAD-SUBDIVISION-1` |
| `rs-patches` | 両方 | `GE-Proton11-17-RS-PATCHES-1` |

`patches/dxvk/prepare-rs.sh` は、GE-Proton が指定する DXVK コミットを起点に、ビルド用の detached HEAD で選択した機能を取り込みます。全部入りでは DFR、quad subdivision、GE-Proton の DXVK パッチの順に適用します。DXVK リポジトリの機能ブランチはそれぞれ独立して保守します。

`rs-dfr-settings-ipc.patch` は、公開されている DFR のコミットに設定 IPC を加えるパッチです。設定 IPC を含む DFR のコミットを公開した後は、`rs-refs` の DFR ピンと IPC パッチの適用手順を同時に更新してください。

Quad subdivision のピンは GE-Proton の DXVK コミットを起点にしています。公開側に旧履歴がある間は、ビルド用チェックアウトで旧ピンから独自コミットを載せ替え、結果が `rs-refs` に記録されたツリーと一致することを検証します。新しい履歴を公開した後は移行用の3フィールドを削除できます。

`rs-qs-settings-ipc.patch` は、Quad subdivision のピンに Manager IPC を追加します。IPC を含む公開コミットへピンを更新するときは、このパッチの適用手順も更新してください。

## ローカルビルド

ビルド専用のチェックアウトで、対象の Proton ブランチから実行します。

```sh
git -c fetch.recurseSubmodules=false submodule update --init --recursive
./patches/protonprep-valve-staging.sh
mkdir build
cd build
../configure.sh --build-name=local-rs-x86_64 --container-engine=docker
make -j"$(nproc)" redist
```

DXVK の組み込みだけを検証する場合は、DXVK サブモジュールを初期化して `bash patches/dxvk/prepare-rs.sh` を実行し、`dxvk/package-release.sh` でビルドします。系統ごとに GE-Proton のピンを指す新しいチェックアウトを使ってください。

## GitHub Actions

対象ブランチへの push で、x86-64 用 Proton の `.tar.zst` と SHA-512 を開発成果物として生成します。注釈付きタグを push すると、そのコミットをビルドしてタグごとの GitHub Release に同じ 2 ファイルを添付します。タグは `VERSION`、大文字の系統名、1 以上の版番号をハイフンでつなぎます。再実行時は、既に公開済みのアーカイブとチェックサムを保持します。公開にはリリースジョブの `contents: write` が必要です。

GE-Proton を更新するときは、同じ上流リリースを 3 ブランチに取り込みます。`patches/dxvk/rs-refs` を確認し、3 系統すべてのビルドを検証してから新しい注釈付きタグを作ります。

公開ジョブの修正を含めて最初からビルドし直すには、修正済みコミットに次の版番号のタグを付けて push します。失敗した実行を再実行すると、その実行を開始したコミットのワークフローが使われます。
