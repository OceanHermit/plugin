---
description: 今のリポジトリに、セキュリティの自動チェック（GitHub Actions・.gitignore・Dependabot など）をそろえる
---

secure-dev の決まりを、このリポジトリでも働くようにそろえます。
**変更の前に、何を足すかを一覧にしてユーザーに確認してください。** すでにあるファイルは上書きせず、足りない分だけ足してください。

1. `scripts/security-check.sh`: `${CLAUDE_PLUGIN_ROOT}/scripts/security-check.sh` をコピーする。GitHub Actions からも使うため。
2. `.github/workflows/security-check.yml`: `${CLAUDE_PLUGIN_ROOT}/templates/security-check.yml` をコピーする。
3. `.github/dependabot.yml`: `${CLAUDE_PLUGIN_ROOT}/templates/dependabot.yml` をもとに作る。package.json などがあれば、その ecosystem も足す。
4. `.gitignore`: `${CLAUDE_PLUGIN_ROOT}/templates/gitignore-secrets.txt` の行のうち、足りないものを足す。
5. `.npmrc`: package.json があれば `ignore-scripts=true` を足す。
6. `CLAUDE.md`: 「作るとき・公開するときは secure-dev の決まりに従う」と、そのリポジトリ専用の注意（公開先・使っているサービス）を数行で書く。
7. クラウドのセッション（claude.ai/code）でもこのプラグインが働くよう、`.claude/settings.json` に次を足す（すでにあればそのまま）。

```json
{
  "extraKnownMarketplaces": {
    "oceanhermit": { "source": { "source": "github", "repo": "OceanHermit/plugin" } }
  },
  "enabledPlugins": { "secure-dev@oceanhermit": true }
}
```

最後に `bash scripts/security-check.sh` を走らせ、結果をユーザーに説明してください。
