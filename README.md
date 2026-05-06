# rawbench

`rawbench` は、macOS の ImageIO / Core Image を使って RAW ファイルの読み出し性能を計測する Swift CLI ツールです。埋め込みプレビュー取得、ハーフデコード、フルデコードの所要時間をまとめて確認できます。

## できること

- RAW フォルダを再帰的に走査
- メタデータ取得
  - カメラ機種名
  - ピクセル寸法
- RAW 内の埋め込みプレビュー取得と計測
- `--full` 指定時のハーフデコード / フルデコード計測
- 全ファイル並列での埋め込みプレビュー取得スループット計測
- 先頭サンプルの PNG 書き出し

対応拡張子は `arw`, `cr2`, `cr3`, `nef`, `raf`, `orf`, `dng`, `rw2` です。

## 動作環境

- macOS 14 以上
- Swift 5.10
- Xcode / Apple SDK が利用できる環境

`CIRAWFilter` と `CGImageSource` を使うため、macOS 専用です。

## ビルド

```bash
cd rawbench
swift build
```

## 使い方

```bash
cd rawbench
swift run rawbench <RAWフォルダのパス> [--full] [--out <出力先ディレクトリ>]
```

例:

```bash
cd rawbench
swift run rawbench ../Sample
swift run rawbench ../Sample --full
swift run rawbench ../Sample --full --out /tmp/rawbench-report
```

### オプション

- `<RAWフォルダのパス>`: 再帰走査する入力フォルダ
- `--full`: 埋め込みプレビューに加えてハーフデコードとフルデコードも計測
- `--out <dir>`: サンプル PNG の書き出し先。省略時は `/tmp/cull-phase0`

## 出力

標準出力にはタブ区切りのレポートを出します。

```text
file    model   MP  embed(ms)  embedSize   full(ms)  half(ms)  error
```

各行には次の情報が入ります。

- `file`: ファイル名
- `model`: TIFF メタデータから取れたカメラ機種名
- `MP`: 元画像の総画素数
- `embed(ms)`: 埋め込みプレビュー取得時間
- `embedSize`: 取得した埋め込みプレビューのサイズ
- `full(ms)`: フルデコード時間
- `half(ms)`: `scaleFactor = 0.5` でのデコード時間
- `error`: 失敗時のエラー文字列

最後に平均値サマリを出します。

- `avg embed`: 埋め込みプレビュー取得の平均時間
- `avg full`: フルデコードの平均時間
- `avg half`: ハーフデコードの平均時間
- `parallel embed (100枚換算)`: 全件並列取得時間を 100 枚あたりに換算した目安

## 生成されるファイル

`--out` で指定したディレクトリに、目視確認用の PNG を書き出します。

- `<name>_embed.png`: 最初に成功したファイルの埋め込みプレビュー
- `<name>_full.png`: `--full` 指定時、最初に成功したファイルのフルデコード結果

## 実装メモ

- 埋め込みプレビュー取得は `CGImageSourceCreateThumbnailAtIndex` を使用
- フルデコード / ハーフデコードは `CIRAWFilter` を使用
- ハーフデコードは `scaleFactor = 0.5`
- 並列計測は `TaskGroup` で全ファイルを同時に投げる単純なスループット確認

## 注意

- 現在の `main.swift` の usage 表示には旧名 `Phase0` が残っていますが、実際の実行ターゲット名は `rawbench` です。
- `parallel embed (100枚換算)` は実ファイル数から 100 枚へ比例換算した参考値です。厳密な 100 枚固定ベンチマークではありません。
