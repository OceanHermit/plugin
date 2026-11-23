# OceanHermit の Claude Code プラグイン

自分用の Claude Code プラグインを置くマーケットプレイス（プラグインの置き場）。

## secure-dev

AI で自作アプリを作るときの、**作るとき・公開するときのセキュリティの決まり** と **自動チェック**。
どのリポジトリで作業しても、同じ決まりが働くようにする。

| 中身 | 何をするか |
|---|---|
| スキル `secure-dev` | 作る・直す・公開するときに Claude が読む決まり（公開しない・持たない／鍵のかけ忘れ／こじ開け／騙す・乗っ取る） |
| フック | `git commit` / `git push` の前に自動チェック。NG なら止める。`.env` の作成・強制プッシュ・`curl \| bash` を止め、パッケージ・スキル・MCP の追加とまとめて消す操作は確認を出す |
| `/secure-dev:check` | セキュリティチェックを走らせて、結果を説明する |
| `/secure-dev:prepublish` | 公開前チェックリストを一緒に確かめる |
| `/secure-dev:setup` | 今のリポジトリに GitHub Actions のチェック・`.gitignore`・Dependabot などをそろえる |

### 入れ方

**自分の PC（Claude Code）** で、一度だけ次を打つ:

```
/plugin marketplace add OceanHermit/plugin
/plugin install secure-dev@oceanhermit
```

**クラウド（claude.ai/code）** では毎回まっさらな環境で始まるので、使うリポジトリの
`.claude/settings.json` に次を書いておく（`/secure-dev:setup` が足してくれる）:

```json
{
  "extraKnownMarketplaces": {
    "oceanhermit": { "source": { "source": "github", "repo": "OceanHermit/plugin" } }
  },
  "enabledPlugins": { "secure-dev@oceanhermit": true }
}
```

### 誤検知のとき

チェックを消さずに、リポジトリ直下の `.security-allow` に許してよい文字列を 1 行ずつ書く。

```
# ウィジェットは Firebase の Web 用キー（公開前提）を REST で使う
neko-zukai/widget/widget.js:4
```

### 動く環境

- フックとチェックは bash で書いてある。Mac / Linux はそのまま動く。
- Windows は Git for Windows（Git Bash）が入っていれば動く（Claude Code も Git Bash を使う）。

### このプラグイン自体の安全

プラグインは「③騙す・乗っ取る」の入り口にもなる。このリポジトリは自分だけが書き換え、
他人のプラグインを混ぜない。変更はプルリクエストで中身を見てから入れる。
