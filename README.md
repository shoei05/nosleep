# nosleep

macOS のスリープを `pmset` で切り替える小さな CLI です。蓋を閉じても Wi-Fi などの接続を残したまま使いたいときに使えます。

## 概要

- `nosleep on [duration]` で NoSleep を有効化します。
- `nosleep off` で NoSleep を解除します。
- `nosleep status` で現在の状態を確認できます。
- `nosleep on` のデフォルトは 1 時間です。
- `90m`、`2h`、`forever` のような時間指定に対応しています。

`on` と `off` はどちらも system-wide な `pmset` を変更するので、管理者パスワードが必要です。  
一方で、自動オフは `nosleep on` 実行時に予約されるため、タイマー満了時には追加のパスワードを求めません。

## インストール

```bash
./install.sh
```

または手動で:

```bash
cp bin/nosleep ~/.local/bin/nosleep
```

`~/.local/bin` に PATH が通っていない場合は、シェル設定を調整してください。

## 使い方

```bash
# 1時間 NoSleep を有効化
nosleep on

# 時間を指定して有効化
nosleep on 90m
nosleep on 2h

# タイマーなし
nosleep on forever

# 手動で解除
nosleep off

# 状態確認
nosleep status
```

## 動作メモ

### クラムシェル時の挙動

有効化中はクラムシェルにしても Wi-Fi などの接続は残る前提です。  
ただし、バッグの中や通気の悪い場所に入れると冷却が十分でなく、熱がこもりやすくなります。少し熱いと感じたら、`nosleep off` を忘れていないか確認してください。

### off 時に残す設定

`nosleep off` は `disablesleep` だけを OFF に戻します。以下は意図的にそのまま残します。

- `sleep 0`
- `displaysleep 0`
- `standby 0`
- `tcpkeepalive 1`
- `womp 1`

つまり、off にしたあともスクリーンセーバー関連の挙動は実質デフォルトでオフのままです。この状態を変えたい場合は、自分の AI に相談しながらカスタマイズしてください。

## セキュリティ

このリポジトリは小さいので、心配な人はリポジトリ全体を自分で確認してから使ってください。  
やっていることは `sudo` 経由で `pmset` を実行し、必要なら自動オフ用のバックグラウンド処理を予約するだけです。
