# Changelog（変更履歴）

利用者に影響する主要な変更を記録します。リリースタグは付けず日付ベースで記載します
（同梱 OSS イメージの実バージョンは `docker-compose.yml` が単一の真実）。
既存環境への反映手順は [docs/operations.md「更新（最新コードに追従する）」](docs/operations.md#更新最新コードに追従する) を参照してください。

## 2026-12-25

### Security

以下は `genai-ai-api-onpre`・`genai-web-onpre` の変更を含みます。本リポジトリとあわせて更新してください。

- **Keycloak を 26.8.3-0 に上げました** — 認証前の大きな要求でメモリが尽きる問題（CVE-2026-112206）などの修正を含みます。早めの更新をお勧めします。**初回の起動で認証 DB（`keycloak-db`）の移行が走るため、更新の前に `./scripts/backup.sh full` で控えを取ってください**（数分止まります）。移行した DB に古い版の Keycloak をつなぐ使い方はサポートされません。前の版へ戻す手順は [docs/backup-restore.md](docs/backup-restore.md) の「切戻し手順」にあります。ボリュームを消して控えから戻す手順なので、添付ファイルも含む `full` の控えが要ります
- **nginx を 1.30.9 に上げました** — TLS 1.3 の keepalive 接続で落ちる問題（CVE-2026-141128）などの修正を含みます
- **Mailpit を v1.35.1、Dozzle を v11.6.3 に上げました** — それぞれ [GHSA-9m8h-fcwh-x67p](https://github.com/axllent/mailpit/security/advisories/GHSA-9m8h-fcwh-x67p)、[GHSA-5mcx-3wrg-pvwj](https://github.com/amir20/dozzle/security/advisories/GHSA-5mcx-3wrg-pvwj) の修正を含みます
- **Node.js を 24.24.0 に上げました** — api と worker のイメージ、AI アプリの見本（`echo-exapp`）の土台です。2026-12-09 公開のセキュリティ修正を含みます
- **sandbox の pillow の CVE-2026-137940 を、期限つきで検査の除外に登録しました** — 修正版がまだ無いためです（`sandbox/osv-scanner.toml`・期限 2027-01-07）。影響は、コードを実行した利用者自身のプロセスが落ちることに限られます
- **api（`genai-ai-api-onpre`）** — node-html-parser を 9.0.22（css-what・domutils の修正を含む）、qs を 6.16.2、mysql2 を 3.26.2、bowser を 2.15.1 に上げました。HTML の添付とナレッジの文書では、閉じていないコメント（`<!--`）より後の文字が本文に入らなくなりました
- **web（`genai-web-onpre`）** — es-toolkit を 1.54.0、parse5 を 8.1.1、bowser を 2.15.1 に上げました

## 2026-12-12

### Security

以下は `genai-ai-api-onpre`・`genai-web-onpre`・`genai-workflow-runner` の変更を含みます。本リポジトリとあわせて更新してください。

- **Mailpit の Web UI と REST API に Basic 認証を付けました** — ユーザーは `admin`、パスワードは `secrets/mailpit_ui_password` の中身です。**すでに動いている環境は、更新の前に `./scripts/gen-secrets.sh` を一度実行してください**（既存の秘密値はそのまま残ります）。認証ファイル `secrets/mailpit_ui_auth` が無いと Mailpit は起動しません。詳しくは [docs/operations.md「メール送信（Mailpit と本番 SMTP）」](docs/operations.md#メール送信mailpit-と本番-smtp)
- **管理の画面（Keycloak の直通・Mailpit・Dozzle）のポートを、新しい `MGMT_BIND`（既定 `127.0.0.1`）で bind するようにしました** — `HTTP_BIND` を LAN のアドレスにしても、動くのは nginx（80/443/8443）だけになります。別の機械から管理の画面を開くときは、SSH のポート転送を使ってください
- **nginx の `/api/` に、流量と同時接続の上限を付けました** — 利用者ごとに毎秒 10 件（瞬間 60 件）・同時 8 接続、IP ごとに毎秒 50 件（瞬間 300 件）・同時 64 接続で、生成の要求（チャット・画像・RAG の回答・判定・コード実行・AI アプリの呼び出しなど）は利用者ごとに同時 3 件までです。超えると 429 を返します。`/api/` の本文の上限は 48MB（api の `API_JSON_BODY_LIMIT` と同じ）になりました。詳しくは [docs/operations.md「API の要求の上限（レート制限と本文の大きさ）」](docs/operations.md#api-の要求の上限レート制限と本文の大きさ)
- **署名付き URL でのアップロード（8443）の 1 回あたりの大きさを、`S3_UPLOAD_MAX_BYTES`（既定 128MiB）までにしました** — 空・0・単位付き・数でない値は既定に戻ります
- **api・worker・sdcpp にメモリの上限を付けました** — 既定は api 4608MB（`API_MEM_LIMIT`）・worker 1536MB（`WORKER_MEM_LIMIT`）・sdcpp 8GB（`SDCPP_MEM_LIMIT`）です。sdcpp で 1024×1024 以上の画像や大きいモデルを使うときは `SDCPP_MEM_LIMIT` を上げてください。決め方と実測は [docs/env-reference.md](docs/env-reference.md) の「メモリの上限」の節にあります
- **同梱のイメージを更新しました** — Dozzle v11.6.0（[GHSA-xj58-3p3q-g3j8](https://github.com/advisories/GHSA-xj58-3p3q-g3j8)・[GHSA-9cxj-2h3q-79m4](https://github.com/advisories/GHSA-9cxj-2h3q-79m4)）、Ollama 0.40.21（[GO-2026-6859](https://pkg.go.dev/vuln/GO-2026-6859)・[GO-2026-6860](https://pkg.go.dev/vuln/GO-2026-6860)・[GO-2026-6866](https://pkg.go.dev/vuln/GO-2026-6866)）、Mailpit v1.34.1、SeaweedFS 4.56、Text Embeddings Inference cpu-1.10.1 です。Ollama の OpenAI 互換の API は、`temperature`・`top_p` を送らないとき、1.0 ではなくモデル自身の既定値を使うようになっています
- **api（`genai-ai-api-onpre`）**
  - **添付とナレッジの文書（PDF・HTML・docx・xlsx）を、別のプロセスで、時間とメモリの上限つきで読むようにしました** — 1 つの api で同時に読むのは 2 件までです。展開すると大きくなりすぎる文書や、行と列が多すぎる表は、「大きすぎる」として読みません
  - **ストレージから読む前に大きさを確かめるようにしました** — ナレッジの元の文書は `KNOWLEDGE_MAX_BYTES`、文字起こしの音声は新しい `TRANSCRIPTION_MAX_AUDIO_BYTES`（既定 128MiB）を超えると処理しません
  - **チャットの発言の書き込みに上限を付けました** — 1 回 25 件まで・1 件 1MiB まで・1 つのチャットに 1,000 件までで、超えると 400 を返します。発言の一覧の取得はページ分けに対応しました（上限の内のチャットは今までどおり全件が返ります）
  - **法令 RAG の質問は 2,000 字まで、画像生成の `initImage`・`maskImage` は PNG か JPEG で大きさの上限の内のものだけを受け付けます** — 超えたものは 400 を返します。旧来の `POST /rag/documents` にも `KNOWLEDGE_MAX_CHARS`・`KNOWLEDGE_MAX_CHUNKS` が効くようになりました
  - **トークンの無い `/api` の要求は、本文を読まずに 401 を返します。利用者が接続を切ったら、LLM と画像生成の処理も止めます**
  - **AI アプリの応答を、`EXAPP_HTTP_TIMEOUT_MS` の 1 つの締切（本文の読み込みを含む）と `EXAPP_MAX_RESPONSE_BYTES`（既定 32MiB）で区切るようにしました** — 成果物が 20 件を超える応答はエラーにします。受け取りの回数が `EXAPP_MAX_RECEIVE_COUNT`（既定 720）を超えたジョブは、呼び出しを繰り返さずに終えます。実行中に履歴を消したジョブも、キューに残らずに終わります
  - **メールで利用者を探すとき、メールが完全に一致する利用者（大文字と小文字は区別しない）だけを採るようにしました** — 一致しない・複数が一致するときは、知らない利用者と同じく 404 を返します
  - **チームの管理者の権限を、そのチームでの管理者の設定だけで決めるようにしました** — 別のチームでの操作で、realm の `TeamAdmin` グループが外れることもなくなりました
  - **AI アプリの実行の履歴の一覧は、ストレージに移した入力を読まなくなりました** — 入力は 1 件ずつの取得で読みます（web は、履歴の入力を開いたときと「会話を続ける」のときに読みます）
- **web（`genai-web-onpre`）**
  - **URL のクエリから、チャットと翻訳を自動では送らないようにしました** — クエリの値は入力欄に入るだけで、送るのは利用者の操作の後です
  - **AI アプリの「会話を続ける」の受け渡しを、同じアプリ・同じブラウザのセッションに限り、サインアウトで消すようにしました**
  - **API の経路に埋め込む値を符号化し、`.`・`..`・`#`・`\` の区切りを含む経路は送らないようにしました**
  - **図（mermaid）のラベルを、HTML ではなく SVG の文字で描くようにしました** — 図の中の指定で HTML のラベルに戻すこともできません
- **`genai-workflow-runner`（0.4.0）**
  - **`gwr serve` は、`GWR_API_KEY` が無いか空のとき、ループバック以外のアドレスで待ち受けるのを拒みます** — ループバックではキーなしで今までどおり動きます。キーは本文を読む前に確かめ、本文は `GWR_MAX_BODY_BYTES`（既定 32MiB）まで（超えると 413）です。同梱の `deploy/gwr-onpre.compose.yml` も、`GWR_API_KEY` が無いと起動しません
  - **`/invoke` に締切と同時実行の上限を付けました** — 既定は 25 秒（`GWR_INVOKE_TIMEOUT`。超えると `RUN_DEADLINE_EXCEEDED`）と同時 8 件（`GWR_MAX_CONCURRENT_INVOKES`。超えると 503）です。長くかかるフローは `Idempotency-Key` を付けて呼ぶと、202 と `status_url` が返ります
  - **委譲先が返す `status_url` は、`endpoint` と同じオリジン（または相対パス）のものだけを問い合わせます** — 違うときは何も送らず `ENDPOINT_STATUS_URL_FOREIGN` で止まります
  - **入力の値を、宣言した `type` と `items` で照らすようにしました** — 型が合わない値は `INVALID_TYPE`、選択肢に無い値は `NOT_IN_ITEMS`、真偽値・NaN・Inf の数は `NOT_NUMERIC` で拒みます
  - **実行の締切と手順の数の上限、xlsx の形の上限（列 1,000・セル 2,000,000。`XLSX_TOO_LARGE`）、CEL の関数の許可リストの判定、参照の長さの上限（2,048 字）を足しました** — ノードの想定外の例外は `NODE_FAILED` などの理由のコードで返ります

### Changed

- **全部のコンテナの時間帯を `GENAI_TZ` 1 つで決めるようにしました。既定は日本時間（`Asia/Tokyo`）です** — 各サービスに環境変数 `TZ` として渡り、プロセスの時刻とログの時刻（api のログの `time`・nginx のアクセスログなど）が `+09:00` で出ます。UTC に戻すには `.env` に `GENAI_TZ=UTC` と書きます。詳しくは [docs/operations.md「時間帯（日本時間と UTC）」](docs/operations.md#時間帯日本時間と-utc)
- **業務 DB と `keycloak-db` のサーバの `timezone` は UTC に固定しました** — compose が `timezone=UTC` と `TZ`・`PGTZ`=UTC を明示します。DB のログの時刻（`log_timezone`）だけが `GENAI_TZ` に従います。DB の中の日時のデータは変わりません
- **`LLM_BUDGET_TZ` と pg_cron の `cron.timezone` が、書かなければ `GENAI_TZ` に従うようになりました** — 既定はどちらも今までどおり `Asia/Tokyo` です
- **一度きりのサービス `tzdata-init` とボリューム `tzdata` を足しました** — 時間帯のデータが入っていないイメージ（api・worker・ollama・seaweedfs など）に、nginx のイメージから写したデータを読み取り専用でつなぎます
- 更新すると、`docker compose up -d` で全部のコンテナが一度作り直されます（データのボリュームはそのまま）

## 2026-12-11

### Changed

- **期限を過ぎたチャットと LLM の使用量の記録を、DB の中のジョブ（pg_cron v1.6.8）で消すようにしました** — 業務 DB のイメージに pg_cron を入れ、新しい初期化サービス `postgres-cron-init` がジョブを作ります（`postgres/cron/ttl-jobs.sql`）。チャット（`chats`。発言の `messages` は一緒に消える）は 5 分ごとに最大 100 件、使用量の記録（`llm_usage`）は 5 分ごとに最大 10,000 行を消します。システムプロンプト（`system_contexts`）と、期限の無い行は消しません。詳しくは [docs/operations.md「期限を過ぎたデータの削除」](docs/operations.md#期限を過ぎたデータの削除pg_cron)
- **業務 DB のイメージのタグが `genai-postgres-onpre:pg16-pgvector0.8.7-pgbigm1.2-pgcron1.6.8` になりました** — postgres の起動時に pg_cron を読み込むため、compose の postgres に `command` を足しました。ジョブの時刻は日本時間（`cron.timezone=Asia/Tokyo`）です
- **`LLM_USAGE_CLEANUP_INTERVAL_MS` を削除しました** — 使用量の記録の削除は worker から DB のジョブに移りました。`.env` に書いてあっても使われません（消して構いません）
- **`LLM_BUDGET_TZ` の既定を `UTC` から `Asia/Tokyo`（日本時間）に変えました** — 更新すると、cloud の予算の日と月の区切りと、使用量の画面の日付が日本時間で切られます。`.env` に `LLM_BUDGET_TZ=UTC` と書いてある場合は、その値のまま動きます（`.env.example` から作った `.env` には `UTC` が入っています。日本時間にするなら書き換えるか消してください）

以下は `genai-ai-api-onpre` の変更とあわせて入れてください（api 側で worker の使用量の削除がなくなり、チャットの期限が発言のたびに延びるようになります）。

**すでに動いている環境**は、postgres の作り直し（再起動）が要ります。作り直す前に業務 DB のバックアップを取ってください。

```bash
docker compose build postgres
docker compose up -d postgres   # pg_cron を読み込ませる
docker compose up -d            # migrate の後に postgres-cron-init がジョブを作る
docker compose exec nginx nginx -s reload
```

secrets オーバーレイ運用なら、build / up とも 2 ファイル指定（`-f docker-compose.yml -f docker-compose.secrets.yml`）にします。

### Added

- `LICENSES-THIRD-PARTY/pg_cron_PostgreSQL-License.txt`（pg_cron v1.6.8 の LICENSE、PostgreSQL License）

## 2026-12-06

### Security

- **realm でメールの確認（Verify email）を有効にしました** — これまでは、利用者がアカウント画面で自分のメールを、まだ使われていない他人のアドレスへ確認なしで変えられ、そのアドレスでチームに追加されると別人のアカウントが入りえました。有効にすると、新しいアドレスのリンクを踏むまでメールは変わりません
- **api に `KEYCLOAK_ADMIN_REQUIRE_EMAIL_VERIFIED` を渡せるようにしました（既定 `false`）** — `true` にすると、チーム作成・メンバー追加でメールの確認が済んだ利用者だけを採用します
- **`scripts/create-user.mjs` は、招待なし（`SEND_INVITE=0`）で作る利用者を確認済みにします** — 招待ありは従来どおり、招待リンクで本人が確認します

**既存の環境**は realm に自動では反映されません。[docs/operations.md「メールの確認を必須にする」](docs/operations.md#メールの確認を必須にする) の順番（realm を有効にする → 既存の利用者をそろえる → api で必須にする）で反映してください。順番を逆にすると、正しい利用者もチームに追加できなくなります。

### Changed

以下は `genai-ai-api-onpre` と `genai-web-onpre` の変更を含みます。本リポジトリとあわせて更新してください（手順は下）。

- **インターネット上の AI アプリ（公開の https の宛先）は、許可リスト `EXAPP_INVOKABLE_HOSTNAMES` に書いたホスト名だけを登録・呼び出しできるようになりました** — 既定は空で、公開の宛先はすべて拒否します。書き方と、共有のドメインを `*.` でまとめて許可しない注意は [docs/env-reference.md「公開の宛先の許可リスト」](docs/env-reference.md#公開の宛先の許可リストexapp_invokable_hostnames) を参照してください。ローカルの AI アプリ（コンテナ名・localhost・プライベートのアドレス）は従来どおり `EXAPP_ALLOW_PRIVATE_ENDPOINTS` と `EXAPP_ENDPOINT_ALLOWLIST` で許可します
- **api にも AI アプリの宛先の設定（`EXAPP_ALLOW_PRIVATE_ENDPOINTS`・`EXAPP_ENDPOINT_ALLOWLIST`・`EXAPP_INVOKABLE_HOSTNAMES`）を渡すようにしました** — api が登録・更新・複製の時にも宛先を検査するようになったためです。これまでは worker にだけ渡していたので、新しい api では、ローカルの AI アプリの登録が 400 で止まります。worker と同じ値が使われます

### Added

- **LLM の使用量の記録と、使用量の画面（「使用量」・`/usage`）** — 呼び出しごとにモデル・用途・トークン数・推計の費用を記録し、利用者は自分の分を日別・モデル別・用途別に見られます。プロンプトと出力の本文は記録しません。記録は 364 日で worker が消します（間隔は `LLM_USAGE_CLEANUP_INTERVAL_MS`）
- **cloud のモデル（`openai`・`anthropic`・`gemini`・`bedrock`）の価格表と予算の上限** — `LLM_PRICING_JSON`・`LLM_BUDGET_USD_DAILY`・`LLM_BUDGET_USD_MONTHLY`・`LLM_BUDGET_TZ` を api に渡せるようにしました。**cloud のモデルを使っている場合、価格表に無いモデルは呼ばずに止まります（503）。** 上限は全利用者の合計で数えるソフトな上限です。ローカルのモデルだけなら設定は要りません。詳しくは [docs/env-reference.md「使用量の記録と cloud の予算上限」](docs/env-reference.md#使用量の記録と-cloud-の予算上限)

### 更新手順（AI アプリの宛先と使用量）

1. `.env` に足す値を確かめます（`.env.example` の該当の行を参照）。
   - ローカルの AI アプリを使っている場合：`EXAPP_ALLOW_PRIVATE_ENDPOINTS` と `EXAPP_ENDPOINT_ALLOWLIST` は今の値のままで、api にも渡ります
   - インターネット上の AI アプリを使っている場合：`EXAPP_INVOKABLE_HOSTNAMES` にそのホスト名を書きます
   - cloud のモデルを使っている場合：`LLM_PRICING_JSON` に使うモデルの価格を書きます。必要なら `LLM_BUDGET_USD_DAILY`・`LLM_BUDGET_USD_MONTHLY`・`LLM_BUDGET_TZ` も
2. 更新して作り直します。DB のマイグレーション（`20261206000000_llm_usage`）は、`up` の時に migrate が当てます。

```bash
./scripts/backup.sh full   # 前の版へ戻すときのため
git pull
git -C ../genai-ai-api-onpre pull
git -C ../genai-web-onpre pull
./scripts/build-web.sh     # 使用量の画面を含む web をビルドし直す
docker compose build       # api / migrate のイメージを作り直す
docker compose up -d       # migrate がマイグレーションを当て、api と worker が作り直されます
docker compose exec nginx nginx -s reload   # api を作り直したので nginx を読み直す
```

- 価格表・予算・時間帯の値が読めないと、api は起動しません。`docker compose logs api` に変数名が出ます
- `COMPOSE_PROFILES` を `.env` に書かずにコマンドの前に付けて起動している場合は、`build`・`up` にも同じ値を付けてください。secrets オーバーレイ運用なら 2 ファイル指定にします

## 2026-12-05

`genai-web-onpre` の変更も含みます。本リポジトリを更新するときは、web もあわせて更新してください（手順は下）。

### Security

- **nginx を 1.30.7 → 1.30.8 へ**（CVE-2026-132779。[nginx security advisories](https://nginx.org/en/security_advisories.html)）— `ssl_early_data` を有効にしたときに CPU を使い過ぎる不備の修正です（本構成はこの設定を使っていません）。nginx と、ElasticMQ の初期化（elasticmq-init）の両方のイメージです。設定と既定値の変更はありません
- **Mailpit を v1.33.0 → v1.34.0 へ**（[GO-2026-6859](https://pkg.go.dev/vuln/GO-2026-6859)）— Go 1.27.4 でビルドされた版です。古くから非推奨だった起動の旗が除かれ、起動時の設定の検査が増えましたが、本構成が使う `MP_SMTP_AUTH_*` は引き続き使えます
- **Text Embeddings Inference（TEI）を cpu-1.9.3 → cpu-1.10.0 へ**（CVE-2026-108857）— 設定した API キーを起動のログに書かなくなりました。tei と tei-reranker の両方のイメージです。同じ本文の埋め込みが 1.9.3 と同じ値になることを確かめたので、法令と RAG の埋め込みを作り直す必要はありません
- **コード実行のサンドボックス（sandbox）のベースを `python:3.13.18-slim-trixie` にし、版と digest で固定しました** — 2026-10-25 までの CPython のセキュリティ修正を含み、同梱の pip 26.2.2 の certifi は、秘密鍵が漏れて失効した eMudhra の中間 CA を信頼しません（CVE-2026-133949）。これまでは `python:3.13-slim` で、ビルドした日の版になっていました
- **web（`genai-web-onpre`）**
  - **react-router を 7.18.2 → 7.18.7 へ**（[GHSA-x8j4-g9rr-8j87](https://github.com/advisories/GHSA-x8j4-g9rr-8j87) ほか同じ日の 5 件）— 細工した URL を開いたタブの中だけに及ぶ不備です。7.18.3 以降、リンク・画面の移動・リダイレクトの URL の検査が厳しくなりました
  - **DOMPurify を 3.4.17 → 3.5.0 へ**（[GHSA-qm7q-q8h9-jg8q](https://github.com/advisories/GHSA-qm7q-q8h9-jg8q)・[GHSA-hrxw-jjj6-2g2j](https://github.com/advisories/GHSA-hrxw-jjj6-2g2j)）— 図の描画（mermaid）が使う依存です。どちらも `SAFE_FOR_TEMPLATES` を有効にしたときの不備で、本構成は使っていませんが、配布するビルドに入るので上げました

### Fixed

- **`scripts/law-rag-import.sh` の確認（`RESTORE` の入力）を、端末から読むようにしました** — パイプやリダイレクトで渡した入力では続行せず、端末が無いときは中止します
- **法令 dump を取り込んだ後に api を再起動する手順を、`docs/law-rag-setup.md` に書きました** — api はデータ基準日と法令名の一覧を起動の後に 1 度だけ読むため、再起動しないと前の dump の値が使われ続けます。ingest・差分ビルド・export の後も同じです。取り込みのスクリプトも、最後にこの手順を表示します

### Changed

- **SeaweedFS を 4.54 → 4.55 へ** — 保守の版で、ボリュームとメタデータの形式は変わりません。`scripts/backup.sh`・`scripts/restore.sh` が使うイメージも同じ版にしました

### 更新手順

```bash
./scripts/backup.sh full   # 前の版へ戻すときのため
git pull
git -C ../genai-web-onpre pull
./scripts/build-web.sh     # web を react-router 7.18.7・DOMPurify 3.5.0 でビルドし直す
docker compose pull
docker compose up -d       # nginx・mailpit・seaweedfs・tei などが作り直されます
```

- sandbox の profile を使っている場合は、`docker compose --profile sandbox build sandbox` でイメージを作り直してから `up -d` してください
- api は変わりません。ビルドし直す必要はありません
- `COMPOSE_PROFILES` を `.env` に書かずにコマンドの前に付けて起動している場合は、`pull`・`up` にも同じ値を付けてください

## 2026-11-28

### Security

- **Keycloak を 26.8.2 → 26.8.2-3 へ**（CVE-2026-114938・通称 Java4Shell。[Keycloak の告知](https://www.keycloak.org/2026/11/java4shell-vulnerability-cve-2026-114938)）— 同梱の OpenJDK を 21.0.13 から 21.0.13.1 にした再ビルド版です。AVX-512 VBMI を持つ x86-64 の CPU で、認証の前に Keycloak が Base64 をデコードする値から、OpenJDK のメモリの外へ書き込める不備です。あわせて、Keycloak が勧める暫定策 `JAVA_OPTS_APPEND: '-XX:-UseBASE64Intrinsics'` を keycloak に入れました（26.8.2-3 以降でも残してよい設定です）
- **nginx を 1.30.6 → 1.30.7 へ**（CVE-2026-123007・CVE-2026-118899 ほか、2026-11-18 の 9 件。[nginx security advisories](https://nginx.org/en/security_advisories.html)）— nginx と、ElasticMQ の初期化（elasticmq-init）の両方のイメージです。1.30.7 も範囲に入る CVE-2026-132779 は `ssl_early_data` を有効にしたときの不備で、本構成はこの設定を使っていません

### Fixed

- **初期設定（`scripts/gen-secrets.sh`）が Dozzle のログインのユーザーを作るときに使うイメージを、`docker-compose.yml` の Dozzle と同じ v11.4.3 にしました** — これまでは古い v10.5.3 を取得して使っていました。`docs/operations.md` の手順の例も同じ版にしました

### Changed

- **nginx の HTTP/2 は、1.30.7 でも当面 off のままにしました** — 2026-11-23 の節では「nginx 1.30.7 へ上げるときに HTTP/2 を戻す」と書きましたが、戻すのは別の変更で行います。ブラウザは HTTP/1.1 でつながり、画面の動きは変わりません

### 更新手順

```bash
./scripts/backup.sh full   # 前の版へ戻すときのため
git pull
docker compose pull
docker compose up -d       # keycloak・nginx・elasticmq-init が作り直されます
```

- api はコメントと開発用の設定（`mise.toml`）だけが変わり、web は変わりません。どちらもビルドし直す必要はありません
- `COMPOSE_PROFILES` を `.env` に書かずにコマンドの前に付けて起動している場合は、`pull`・`up` にも同じ値を付けてください（elasticmq-init は `queue` の profile です）

## 2026-11-23

`genai-ai-api-onpre` と `genai-web-onpre` の変更も含みます。本リポジトリを更新するときは、api と web もあわせて更新してください（手順は下）。

### Security

- **PostgreSQL を 16.15 → 16.16 へ**（CVE-2026-116314 を含む 43 件。[16.16 のリリースノート](https://www.postgresql.org/docs/release/16.16/)）— keycloak-db の `postgres:16.16-alpine` と、業務 DB のベースの `pgvector/pgvector:0.8.7-pg16`（同梱の PostgreSQL が 16.16 のもの）の両方です。16.16 には、索引が壊れることのある不備の直しが含まれ、リリースノートは当てはまる索引の作り直し（`REINDEX`）を求めています。本構成で当てはまるのは、業務 DB の GIN 索引 2 本です（bpchar の列の btree と `gist_trgm_ops` の索引はありません）。更新手順の最後で作り直してください
- **SeaweedFS を 4.48 → 4.54 へ**（CVE-2026-128085・CVE-2026-128086 ほか、同梱の Go の依存の修正）— 4.50 から `s3.allowDeleteBucketNotEmpty` の既定が false になり、中身の残っているバケットは削除できなくなります
- **Dozzle を v11.3.2 → v11.4.3 へ**（[GO-2026-6888](https://pkg.go.dev/vuln/GO-2026-6888)・[GO-2026-6809](https://pkg.go.dev/vuln/GO-2026-6809)）
- **nginx の 443 と 8443 で、HTTP/2 を一時的に切りました**（CVE-2026-123007 の暫定策。[nginx security advisories](https://nginx.org/en/security_advisories.html)）— nginx 1.30.7 で直る、HTTP/2 のメモリ破壊の不備への備えです。ブラウザは HTTP/1.1 でつながり、画面の動きは変わりません。nginx 1.30.7 へ上げるときに HTTP/2 を戻します。同じ 1.30.7 で直る CVE-2026-118899（TLS 1.3）は、この暫定策では塞がりません
- **api（`genai-ai-api-onpre`）**
  - **Node.js を 24.15.0 → 24.22.3 へ**（api のイメージ。2026-11-11 の Node.js のセキュリティリリースほか）
  - **`@aws-sdk/xml-builder` を 3.972.43 へ** — fast-xml-parser（[GHSA-474x-hrwr-fgx4](https://github.com/advisories/GHSA-474x-hrwr-fgx4) ／ CVE-2026-126066 ほか）と fast-xml-builder が依存から外れました
  - **effect を 3.22.1 へ**（[GHSA-7589-6fvf-x4pw](https://github.com/advisories/GHSA-7589-6fvf-x4pw) ／ CVE-2026-121707）— DB の移行（prisma）が使う依存です
  - **undici を 7.30.1 → 7.30.2 へ**（2026-11-05 の 6 件）
- **web（`genai-web-onpre`）**
  - **ビルドに使う Node.js を 22.22.2 → 22.23.5 へ**（`scripts/build-web.sh` のイメージも `node:22.23.5-slim` にしました）
  - **vite を 8.0.16 → 8.1.7 へ**（[GHSA-p4f5-76q4-ffq7](https://github.com/advisories/GHSA-p4f5-76q4-ffq7) ほか）— 開発サーバの不備で、配布するビルドには入りません。あわせて、開発用の vitest を 4.1.12、undici を 7.30.2、zod を 4.6.7 に上げました

### Fixed

- **法令調査の出典の見出しに、条の名を出すようにしました** — これまでは法令の題名（と見出しや本文の冒頭）だけで、どの条の出典か分かりませんでした。答えを作るときにモデルへ渡す見出しは前のままです
- **「改正民法の施行日は」のように、題名の直前に「改正」があっても法令を特定するようにしました** — 題名の直前に漢字やカタカナが続く所では当てない決まりのため、【該当なし】になっていました。「移民法」の中の「民法」のように、別の語の一部は引き続き当てません
- **問いに書かれた題名で法令が決まったときは、推定した法令名とのずれの注意を出さないようにしました**
- **答えが参考情報の番号ではなく条の番号（[33条]・[第33条]・[12条の2]）で引用したときも、出典に結び付けるようにしました** — 当てはまる参考情報がちょうど 1 つのときだけ、番号の引用に書き換えます

### Changed

- **`docs/law-rag-setup.md` の方法 B に、2026-11-01 より前の api で作った DB には、本則に条の無い法令の本則が入っていないことと、その直し方を書きました**。`docs/development/law-rag-retrieval.md` の名乗りの判定に、「改正」の例外を書きました
- 同梱のライセンス文（`LICENSES-THIRD-PARTY/Node.js_MIT.txt`）を Node.js v24.22.3 のものにしました（同梱の zlib の版と年の行のほかは、字下げだけが変わります）

### 更新手順

```bash
./scripts/backup.sh full                   # 前の版へ戻すときのため
git pull
git -C ../genai-ai-api-onpre pull
git -C ../genai-web-onpre pull
./scripts/build-web.sh                     # web を Node.js 22.23.5 でビルドし直す
docker compose pull
docker compose build                       # api と業務 DB（postgres）のイメージを作り直す
docker compose up -d
docker compose exec nginx nginx -s reload  # api を作り直すと IP が変わるため
# 業務 DB の GIN 索引 2 本を作り直す（PostgreSQL 16.16 のリリースノートによる）
docker compose exec postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "REINDEX INDEX CONCURRENTLY rag_chunks_chunk_text_bigm_idx" -c "REINDEX INDEX CONCURRENTLY app_laws_for_indexing_content_bigm_idx"'
```

- `COMPOSE_PROFILES` を `.env` に書かずにコマンドの前に付けて起動している場合は、`pull`・`build`・`up` にも同じ値を付けてください
- 法令データを取り込んでいない環境では、`app_laws_for_indexing_content_bigm_idx` は空の索引です。作り直しはすぐ終わります

## 2026-11-14

### Security

- **Keycloak を 26.8.1 → 26.8.2 へ**（CVE-2026-110932 を含む 33 件。[26.8.2 の告知](https://www.keycloak.org/2026/11/keycloak-2682-released)）— 2026-11-07 に nginx で暫定策を入れた不備（ログインしていない要求で theme 名を変えながら送ると、ディスクのキャッシュが増え続ける）を直した版です
- **2026-11-07 の暫定策のうち、組み込みでない theme 名を nginx で 404 にする設定を外しました** — 26.8.2 で根本が直ったためです。自前の theme を足しても、nginx で止まりません。`/auth/resources/` の 1 秒あたりの上限（超えると 429）は、ログインしていない要求が届く経路の備えとして残します

### Changed

- **⚠️ 既存の環境では、上げた後に `./scripts/keycloak-admin-api-scope.sh` を 1 回流してください** — 26.8.2 から、Keycloak の Admin REST API は、トークンに `kc-admin-api` の scope（と、それが付ける audience）が無いと 401 を返します（CVE-2026-19688 の修正。[Upgrading Guide](https://www.keycloak.org/docs/latest/upgrading/#migration-changes)）。上げたときに Keycloak がこの scope を自動で付けるのは `admin-cli` と `security-admin-console` だけで、api が使う `genai-ai-api-admin` には付きません。流さないと、招待やチームのメンバーの追加・削除が失敗します。新しく入れる環境は、realm のテンプレートで付けてあるので要りません。スクリプトは一時の管理者を作って使い、最後に消します。何度流しても結果は同じです

### 更新手順

```bash
./scripts/backup.sh full                   # 前の版へ戻すときに keycloak-db のリストアが要ることがある
git pull
docker compose pull
docker compose up -d                       # keycloak が作り直される
./scripts/keycloak-admin-api-scope.sh      # 既存の環境だけ・1 回（keycloak が healthy になるのを待ってから付ける）
docker compose exec nginx nginx -s reload  # 新しい nginx の設定を読む
```

## 2026-11-07

### Security

- **Mailpit を v1.31.5 → v1.33.0 へ**（[GHSA-379p-g4f4-hq5h](https://github.com/axllent/mailpit/security/advisories/GHSA-379p-g4f4-hq5h) ほか）— 細工した画像を添付したメールで、サムネイルの生成が終わらなくなる不備（v1.32.0 で修正）と、同梱の Go と Go の依存の 4 件（[GO-2026-6809](https://pkg.go.dev/vuln/GO-2026-6809)・[GO-2026-6860](https://pkg.go.dev/vuln/GO-2026-6860)・[GO-2026-6865](https://pkg.go.dev/vuln/GO-2026-6865)・[GO-2026-6866](https://pkg.go.dev/vuln/GO-2026-6866)）を直した版です。v1.32.0 から、HTTP・SMTP・POP3 の同時接続はそれぞれ 1000 までになります
- **Ollama を 0.35.1 → 0.40.13 へ** — 同梱の Go と Go の依存について `govulncheck` が挙げる 88 件のうち、85 件を直した版です（2026-11-07 時点。[GO-2026-6809](https://pkg.go.dev/vuln/GO-2026-6809)・[GO-2026-6865](https://pkg.go.dev/vuln/GO-2026-6865)・[GO-2026-5841](https://pkg.go.dev/vuln/GO-2026-5841)・[GO-2026-5015](https://pkg.go.dev/vuln/GO-2026-5015)・[GO-2026-5029](https://pkg.go.dev/vuln/GO-2026-5029)・[GO-2026-6629](https://pkg.go.dev/vuln/GO-2026-6629) ほか）。残る 3 件（GO-2026-5932・GO-2026-6860・GO-2026-6866）は Ollama の次の版を待ちます。0.40 より前に取得したモデルを、初めて動かすときに裏で作り直す動き（元のモデルを控えとしてディスクに残す）は [v0.40.2](https://github.com/ollama/ollama/releases/tag/v0.40.2) で入りましたが、[v0.40.3](https://github.com/ollama/ollama/releases/tag/v0.40.3) で止められています。0.40.13 で確かめた環境でも、モデルは作り直されず、ディスクの使い方も変わりませんでした。のちの版で作り直しが再開すると、控えの分だけディスクを多く使います
- **Ollama の cloud の機能を既定で切りました**（`OLLAMA_NO_CLOUD=1`）— Ollama は、cloud のモデルを指した要求を ollama.com へ中継します。本構成は手元のモデルだけを使うため、既定で切ります。cloud のモデルへの要求は 403 になり、手元のモデルの動きは変わりません。cloud のモデルを使うときは `.env` で `OLLAMA_NO_CLOUD=0` にしてください
- **Keycloak の theme のファイルの配信（`/auth/resources/`）を、nginx で絞りました**（[GHSA-pm5j-69hm-5c3g](https://github.com/advisories/GHSA-pm5j-69hm-5c3g) ／ CVE-2026-110932 の暫定策）— Keycloak 26.8.1 は theme 名を検証せずにディスクのキャッシュの鍵に使うため、ログインしていない要求でディスクを埋められます。組み込みでない theme 名の要求は nginx が 404 を返して Keycloak へ渡さず、残りの要求には 1 秒あたりの上限（超えると 429）を設けました。開発用に直接公開している Keycloak のポート（既定 `127.0.0.1:8088`）には効きません。`HTTP_BIND` で LAN に開いている環境では、このポートも LAN に開いています。修正版の Keycloak 26.8.2 で直る予定です

### 更新手順

```bash
git pull
docker compose pull
docker compose up -d                       # mailpit と ollama が作り直される
docker compose exec nginx nginx -s reload  # 新しい nginx の設定を読む
```

- `COMPOSE_PROFILES` を `.env` に書かずにコマンドの前に付けて起動している場合は、`pull`・`up` にも同じ値を付けてください（`ollama` は `llm` のプロファイルです）

## 2026-11-01

`genai-ai-api-onpre` 側の変更です。本リポジトリを更新するときは api もあわせて更新してください（手順は下）。

### Security

- **body-parser を 2.3.0 → 2.4.0 へ**（[GHSA-27r3-jxmh-p828](https://github.com/advisories/GHSA-27r3-jxmh-p828) ／ CVE-2026-111181）— 圧縮した要求の本文の後ろに余分なバイトがあると、api のプロセスが落ちる不備です。本文の解析はログインの確認より前に行うため、ログインしていない要求でも届きます。2026-10-24 からは回避策（`inflate: false`）で塞いでいましたが、修正版に上げました。回避策は多層防御として残します
- **qs を 6.16.0 → 6.16.1 へ**（[GHSA-6pq8-jhm2-2vcw](https://github.com/advisories/GHSA-6pq8-jhm2-2vcw) ／ CVE-2026-110816）— `qs.stringify` を `arrayFormat: 'comma'` で呼んだときに、捕捉されない例外が起きる不備です
- **fast-uri を 3.1.8 → 3.1.9 へ**（[GHSA-333x-w4r6-6crp](https://github.com/advisories/GHSA-333x-w4r6-6crp) ／ [GHSA-wjr9-j795-jxcr](https://github.com/advisories/GHSA-wjr9-j795-jxcr) ／ [GHSA-xhq7-xmqj-769h](https://github.com/advisories/GHSA-xhq7-xmqj-769h) ／ [GHSA-w74x-v6f9-j3xg](https://github.com/advisories/GHSA-w74x-v6f9-j3xg)）— DB の移行（prisma）が使う依存で、api の実行用のイメージには入りません

### Fixed

- **法令調査で、法令の正式名称を書いて尋ねても【該当なし】になることがありました** — 問いから法令名らしい語を切り出す処理が、題名の一部（「〜に関する法律施行規則」の「法律施行規則」、「〜業務方法書」の「業務方法」など）を法令名と取り違え、手元に無い法令として扱っていたためです。問いの本文に同梱データの法令の題名がそのまま書かれていれば、その法令を特定するようにし、切り出しの規則も直しました。同梱の法令名 8,975 件をそれぞれ正式名称で尋ねる確認で、【該当なし】は 1,829 件から 0 件になりました（法令データ `law-rag-20261031`）
- **【該当なし】の答えの末尾で、確かめ先として e-Gov 法令検索（<https://laws.e-gov.go.jp/>）を案内するようにしました** — これまでは「正式名称を含めて質問し直してください」と案内していました
- **法令をどう決めたか（判定の結果と経路・決まった法令番号）を、【現行】の答えのときも api のログ（info）に出すようにしました** — 推定した法令名は、同梱データの法令の題名に当たったものだけを出し、当たらなかったものは件数だけを出します。問いの本文と、問いから切り出した語は出しません（これまでは【該当なし】のログに、推定した法令名をそのまま出していました）
- **法令データの取り込み（`tools/law-rag-ingest`）が、本則に条の無い法令の本則を取り込むようになりました** — 本則が条ではなく項だけでできている法令は、本則が取り込まれていませんでした。直下の項をまとめて 1 つのチャンク（見出しは「本則」）にします。配布 dump は `law-rag-20261031` から、この取り込みで作っています（下の 2026-10-31 の節）

### 更新手順（api）

```bash
git -C ../genai-ai-api-onpre pull
docker compose up -d --build api
docker compose exec nginx nginx -s reload  # api を作り直すと IP が変わるため
```

## 2026-10-31

### Data

- **法令 RAG 配布 dump 更新（[`law-rag-20261031`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20261031)）** — e-Gov 2026-10-31 取得分（法令番号 8,975 件）。前版 `law-rag-20261029` の Release notes の「既知の問題」だった、本則に条の無い法令の収録漏れを直しました（本則を収録した法令番号 1,185 件）。前版からの e-Gov のデータの更新分として、新しい法律 1 本（国家社会機能継続性確保施策及び副首都の整備に係る施策の推進に関する法律・2026-10-30 施行）と、施行日を迎えた改正 4 法令 16 条文を含みます。データ基準日は 2026-10-31。法令別の全内訳は Release notes を参照
- この版の Release notes の「既知の問題」（法令の正式名称で尋ねても【該当なし】になることがある）は、2026-11-01 の api の修正で直りました（上の節）。dump の取り直しは要りません
- 前版 [`law-rag-20261029`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20261029)（e-Gov 2026-10-29 取得分・法令番号 7,832 件。前々版から改正・新規 874 条文／187 法令＋廃止・削除 30,104 行／244 法令）と、前々版 [`law-rag-20261003`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20261003)（e-Gov 2026-10-03 取得分・法令番号 7,832 件。`law-rag-20260904` から改正・新規 1,299 条文／281 法令＋廃止・削除 62,267 行／383 法令）は、配布したときにこの CHANGELOG と既定 `RELEASE_TAG` を更新していませんでした。内訳は各版の Release notes を参照
- 法令の件数の数え方：上の件数は法令番号の数です。2026-08-22・2026-09-04 の項の件数（9,537 件・9,518 件）は版の数で、数え方が違います
- `scripts/law-rag-import.sh` と [docs/law-rag-setup.md](docs/law-rag-setup.md) の既定 `RELEASE_TAG` を `law-rag-20261031` へ更新（旧タグも `RELEASE_TAG` 環境変数で引き続き取得可能）。docs の「Releases には最新版 1 つだけを置く」という記述を、過去の版も残している実際の運用に合わせました
- 既存環境の更新手順：`git pull` → `./scripts/law-rag-import.sh --from-release`（法令テーブルのスキーマ変更はないため migrate の再実行は不要です）

## 2026-10-24

`genai-ai-api-onpre` 側の変更です。本リポジトリを更新するときは api もあわせて更新してください（手順は 2026-11-01 の節）。

### Security

- **api が、圧縮した要求の本文（`Content-Encoding` 付き）を受け付けないようにしました** — body-parser の不備（[GHSA-27r3-jxmh-p828](https://github.com/advisories/GHSA-27r3-jxmh-p828) ／ CVE-2026-111181）に対する、勧告が示す回避策（`express.json` の `inflate: false`）です。圧縮した本文の後ろに余分なバイトがあると api のプロセスが落ちる不備で、ログインしていない要求でも届きます。画面からの利用は変わりません。body-parser は 2026-11-01 に修正版へ上げました
- **zod を 4.4.3 → 4.6.7 へ**（[GHSA-mrhx-c7xc-m3w5](https://github.com/advisories/GHSA-mrhx-c7xc-m3w5) ／ CVE-2023-54404）— 長さの制約の無い配列のスキーマに大きな配列を送ると、検証のエラーを溜め続けてメモリを使い切る不備です。api では、ログインした利用者の要求で届きます
- **undici を 7.29.1 → 7.30.1 へ**（[GHSA-4qv8-2p9j-2685](https://github.com/advisories/GHSA-4qv8-2p9j-2685) ／ CVE-2026-109924 ／ [GHSA-f72v-6w45-q472](https://github.com/advisories/GHSA-f72v-6w45-q472) ／ CVE-2026-109841）— `EventSource` の解析と、`fetch()` の SRI（`integrity`）の不備です。api はどちらも使っていませんが、修正版にしました

## 2026-10-22

### Security

同梱イメージ 7 つを、修正の入った版へ更新しました。**既定の構成では Dozzle と Mailpit の UI は `127.0.0.1` に bind し、DB はホストへポートを出しません。`HTTP_BIND` を変えて LAN に出している環境は、早めに更新してください。**

- **Mailpit を v1.30.7 → v1.31.5 へ**（[GHSA-2vgv-6hcp-mf43](https://github.com/axllent/mailpit/security/advisories/GHSA-2vgv-6hcp-mf43) ／ CVE-2026-84697 ／ CVE-2026-46603 ／ CVE-2026-56851）— サムネイルの生成で数 GB のメモリを確保させられる不備、SSRF の拒否リストの抜け、SMTP コマンドの注入などを直した版です。配布バイナリを新しい Go（1.27.2）と `golang.org/x/net` でビルドし直しており、Go の標準ライブラリと x/net 由来の既知の脆弱性もあわせて解消します
- **Dozzle を v10.6.9 → v11.3.2 へ**（GHSA-7hjf-g4w8-w279 ／ GHSA-8683-6wwr-q7rq ／ GHSA-v879-vjhp-gmhc ／ CVE-2026-102332 ／ GHSA-p66q-2gfp-8v55 ／ CVE-2026-73087 ／ CVE-2026-56851 ／ CVE-2026-84445）— Mailpit と同じく、Go の標準ライブラリと x/net 由来の既知の脆弱性もあわせて解消します
- **SeaweedFS を 4.47 → 4.48 へ**（CVE-2026-81870 ／ CVE-2026-84445）— `scripts/backup.sh`・`scripts/restore.sh` が使うイメージも同じ版にしました
- **keycloak-db の PostgreSQL を 16.14 → 16.15 へ**（[PostgreSQL 16.15](https://www.postgresql.org/docs/16/release-16-15.html) の security fix）— 業務 DB も、下の pgvector の更新で 16.15 になります。同じ 16 系のマイナー更新なので、dump と restore は要りません。本構成は 16.15 の告知が手当てを求める拡張（`pgcrypto`・`btree_gist`・`ltree`）と論理レプリケーションを使っていません
- **pgvector を 0.8.5 → 0.8.7 へ**（CVE-2026-103484 ／ CVE-2026-18022・どちらも IVFFlat の索引の構築でのバッファオーバーフロー。CVE-2026-18022 は 32bit の環境だけの問題です）— 本構成の索引は HNSW で、IVFFlat は使っていません。修正は共有ライブラリの差し替えで効きます
- **nginx を 1.30.4 → 1.30.6 へ（njs 1.0.2 を含む）**（CVE-2026-15176 ／ CVE-2026-93479 ／ CVE-2026-95101 ／ CVE-2026-97629 ／ CVE-2026-97205 ／ CVE-2026-90439 と njs の修正。[CHANGES-1.30](https://nginx.org/en/CHANGES-1.30)）— ビルドの構成（configure）は 1.30.4 と同じで、設定の変更はありません
- **Keycloak を 26.7.2 → 26.8.1 へ**（26.7.3〜26.8.1 の security fix。[26.8.1 のリリースノート](https://www.keycloak.org/2026/10/keycloak-2681-released)）— 同梱の `bcprov-jdk18on` も 1.84 → 1.86 になります

### Changed

- **⚠️ Keycloak は更新するとデータベースの形が新しくなり、前の版へは戻せません**：初回の起動で DB のスキーマを自動で移行します（そのぶん起動に時間がかかります）。**更新の前に `./scripts/backup.sh full` を必ず取ってください。** 切り戻しはイメージの版を戻すだけでは済まず、`keycloak-db` のリストアが要ります
- **Keycloak 26.8 では、しばらく操作しないとリフレッシュトークンの期限が早く来ることがあります** — リフレッシュトークンの期限が、利用者のセッションの idle の時間で頭打ちになるようになったためです。画面で再ログインを求められたら、ログインし直してください
- **Dozzle は更新の後に一度ログアウトされます** — v11 でセッションの鍵の持ち方が変わったためです。鍵はコンテナの中に置かれるので、コンテナを作り直すたびに再ログインになることがあります
- **Dozzle のコンテナのイメージ更新の問い合わせは止めてあります** — v11 は既定で、動いているコンテナのイメージについてレジストリへ新しい版を問い合わせます。外への問い合わせを増やさないよう `DOZZLE_IMAGE_CHECK_MODE: 'off'` を設定しました（Dozzle 自身の新しい版の確認はこれまでどおりです）
- **Mailpit は永続ボリュームを持たないため、コンテナの作り直しで受信済みのメールは消えます**（開発用の検証データです）

### 更新手順（既存環境から、この版へ上げるとき）

```bash
./scripts/backup.sh full                   # Keycloak は戻せないため必須
git pull
docker compose pull
docker compose build postgres              # 業務 DB は pgvector の新しい版でビルドし直す
docker compose up -d
```

- 業務 DB は、上の手順のあと任意で `ALTER EXTENSION vector UPDATE;` を流すと、拡張の版の表示が 0.8.7 に進みます。修正そのものはビルドし直した時点で効いています（0.8.5 → 0.8.7 の更新スクリプトは SQL 文を持ちません）。

```bash
docker compose exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "ALTER EXTENSION vector UPDATE;"'
```

## 2026-10-20

`genai-web-onpre` 側の変更です。2026-10-18 の `Content-Security-Policy` と組で働くため、本リポジトリを更新するときは web もあわせて更新してください（手順は下）。

### Security

- **画面が外部の書体を読み込まないようにしました** — 画面の HTML から、Google Fonts の CSS を読み込む `<link>` を外し、書体は端末に入っているものに任せます。書体の指定は変えていないので、端末に Noto Sans JP・Noto Sans Mono があればそれが使われます。画面を開いただけで利用者のアドレスなどが第三者へ渡ることと、外へ出られない網で画面が出るまで待たされることを避けるためです。**古い web のままだと、この読み込みは 2026-10-18 の `Content-Security-Policy` に止められます**
- **チャットなどの Markdown の中の、外部の画像を読み込まないようにしました** — 描くのは、同じ配信元の画像と、端末の中にあるもの（`data:`・`blob:`）だけです。それ以外は読み込まずに、代替テキストと宛先を文字で出します（宛先を開くかどうかは利用者が決めます）。Markdown の中身はモデルの出力や貼り付けた文字で、宛先をこちらで選べないためです
- **図の生成に使う mermaid を 11.16.1 → 12.2.0 へ**（同梱の KaTeX が 0.18.10 になり、[GHSA-238p-pmpm-9mq7](https://github.com/advisories/GHSA-238p-pmpm-9mq7) ／ CVE-2026-103923 を解消します）— 図の見た目は変えていません。mermaid 12 で変わった既定の theme と look を、これまでの値で指定しています
- **DOMPurify を 3.4.16 → 3.4.17 へ**（[GHSA-mrv2-3pqr-j5jr](https://github.com/advisories/GHSA-mrv2-3pqr-j5jr) ／ [GHSA-c6gr-qvv4-5v3f](https://github.com/advisories/GHSA-c6gr-qvv4-5v3f) ／ [GHSA-cg2g-xh64-v4q7](https://github.com/advisories/GHSA-cg2g-xh64-v4q7)）— mermaid が使う依存です。3 件はどれも DOMPurify の特定の設定（`IN_PLACE`・`PARSER_MEDIA_TYPE`・`SAFE_FOR_TEMPLATES`）を使ったときの不備で、mermaid はこれらの設定を使っていませんが、修正版にしました

### Changed

- **配信する画面に elkjs（Eclipse Public License 2.0）が入るようになりました** — mermaid 12 の依存で、図の自動レイアウトに使います。ライセンス本文とソースの入手先は、`genai-web-onpre` の `LICENSES-THIRD-PARTY/elkjs_EPL-2.0.txt` と `NOTICE` にあります（[LICENSES-THIRD-PARTY/README.md](LICENSES-THIRD-PARTY/README.md) の web フロントエンドの節にも案内を置きました）

### 更新手順（web）

```bash
git -C ../genai-web-onpre pull
./scripts/build-web.sh    # web/ を再ビルド・配置（nginx は web/ を都度配信）
```

## 2026-10-18

### Security

- **画面を配る応答に `Content-Security-Policy` を付けました（あわせて `X-Content-Type-Options: nosniff` と `Referrer-Policy: same-origin` も）** — 画面が取りに行ける先を、この配信元と、すでに端末の中にあるもの（`data:` / `blob:`）と、同梱ストレージの公開先（`S3_PUBLIC_ENDPOINT`）だけに限り、**画面を開いただけで利用者の端末から第三者へ要求が出ることがない**ようにしました。あわせて**この画面を枠（frame）に入れて使うことを許しません**。公開先は `.env` の値から組み立てるので、LAN 公開でホスト名やポートを変えても追従します（web の再 build は要りません）。`/auth/`（Keycloak は自分で同じヘッダを返します）と `/api/` には付けません。**反映は nginx の作り直しです**（起動時に 1 度だけ組み立てるため `nginx -s reload` では変わりません）。**作り直すときは起動に使っている `COMPOSE_PROFILES` と同じ値を付けてください**（付けないとメニューが消えます）。付く値と、directive ごとに web のどこが要求するのか、コマンドの形は [docs/operations.md「画面に付けるヘッダ（Content-Security-Policy）」](docs/operations.md#画面に付けるヘッダcontent-security-policy) に書きました

## 2026-10-11

### Added

- **自分の文書を入れて検索・質問できる「ナレッジ集」が増えました** — これまで汎用 RAG は API からしか使えず（`POST /api/rag/documents` にテキストを直接貼る 1 本だけ）、画面も、一覧も、削除も、ファイルの投入もありませんでした。法令調査と同じ形の専用ページを足し、名前を付けたナレッジ集を作って、そこに pdf・docx などのファイルを落として入れられるようにしました。入れた文書は一覧で見えて、消せます。**ナレッジ集は利用者ごとに分かれていて、他の利用者の文書は見えません。** メニューに出るのは `--profile embedding` を有効にしているときだけです（法令調査と同じ条件）
- **検索だけを行う API（`POST /api/rag/search`）が増えました** — 検索して選ばれたチャンクをそのまま返し、**文章の生成はしません**。1 件も当たらなければ空の配列を返します。画面の「チャンク検索確認」がこれを使います。生成を伴う既存の `POST /api/rag/query` は**入出力の形を変えていません**
- **ナレッジ集を選んで質問できるようになりました（`POST /api/rag/ask`）** — 選んだナレッジ集から検索して回答を作ります。回答に付く引用番号にカーソルを置く（フォーカスやタップでも）と、根拠になったチャンクの本文が出ます。画面の「汎用RAG質問」がこれを使います
- **入れた文書の原本を残すようにしました** — 原本をそのまま新しいバケット（`KNOWLEDGE_BUCKET_NAME`・既定 `genai-knowledge`）へ保存し、そこから抽出テキスト、チャンクと埋め込みを順に作ります。どの抽出処理のどの版で作ったかも記録します。**チャットの添付（`genai-files`）とはバケットを分けました**。添付は会話を消せば用済みですが、ナレッジ集の原本は利用者が消すまで残り、後で抽出をやり直すときの元になるためです。**文書を消すと、原本・抽出テキスト・チャンクの 3 つをそろえて消します**（ナレッジ集を消したときは、その中の文書も同じように消えます）
- **投入の上限を 5 変数で調整できるようにしました** — `KNOWLEDGE_MAX_CHUNKS`（1 文書あたりのチャンク数・既定 300）・`KNOWLEDGE_MAX_BYTES`（原本のバイト数・20MiB）・`KNOWLEDGE_MAX_CHARS`（抽出したテキストの文字数・300,000）・`KNOWLEDGE_MAX_PAGES`（pdf のページ数・300）・`KNOWLEDGE_PARSE_TIMEOUT_MS`（1 件の抽出時間・2 分）。意味と既定値は [docs/env-reference.md](docs/env-reference.md) に書きました。**チャットの添付（`ATTACHMENT_*`）とは別の変数です**。用途が違うためで、添付の上限を変えてもナレッジ集には影響しません。**添付と違い、上限を超えたときは切り詰めずに投入そのものを断ります** — ナレッジ集で文書の後半が黙って欠けると、検索で見つからないまま「該当なし」になり、原因が利用者から見えないためです。投入にかかる時間を実質決めるのは `KNOWLEDGE_MAX_CHUNKS` です（1 チャンクごとに埋め込みを作るため）。**既定値はすべて仮置き**で、実測に基づいて見直す予定です
- **S3 バケットの初期化が 4 バケットになりました** — `seaweedfs-init` が作るバケットに `genai-knowledge` を足しました。**既存の環境でも `docker compose up -d` で足りないバケットだけが作られます**（既存のバケットと中身はそのままです）

### Changed

- **これまで API から入れていた文書は、「未分類」という名前のナレッジ集に移ります** — 利用者ごとに 1 つ作って、その人の既存の文書をそこへ入れます。**文書も、チャンクも、埋め込みも失われません**（これまでどおり検索に出ます）。ただし**これらの文書には原本がありません**（原本を残す仕組みが無かったためです）。原本が無い文書は、抽出やチャンクの作り直しができないので、画面でそのことを表示します。作り直したい場合は、同じファイルをもう一度入れ直してください。移行は `docker compose up -d` のときに自動で流れます（手で何か打つ必要はありません）

### Fixed

- **添付した html の `<pre>`（コードの部分）を、改行と字下げを保ったまま読むようにしました** — これまでは `<pre>` の中の改行や字下げが失われ（色付けの無いコードは1行につながります）、色付けしたコードではタグの文字列（`<span class="line">` など）が本文に混ざっていました。チャットの添付と、ナレッジ集に入れる html の両方に効きます。あわせて `<pre>` の中の `<script>` も、ほかの場所と同じく取り除きます。エスケープしていない `<int>` のようなタグに見える部分は、ブラウザの表示と同じく消えます（`vector<int> v;` は `vector v;` になります）。`genai-ai-api-onpre` 側の修正です

### 更新手順（既存環境から、この版へ上げるとき）

このリリースは3つのリポジトリ（`genai-deploy-onpre`・`genai-ai-api-onpre`・`genai-web-onpre`）が
揃って動きます。api は compose が `../genai-ai-api-onpre` からビルドし、web は
`./scripts/build-web.sh` が `../genai-web-onpre` からビルドするため、**3つとも同じ場所に並べて
更新してください**。

```bash
git pull                                   # genai-deploy-onpre
git -C ../genai-ai-api-onpre pull
git -C ../genai-web-onpre pull
./scripts/backup.sh full                   # DB の表が変わるので、上げる前に取っておく
docker compose up -d                       # バケットの追加と DB の移行がここで流れる
docker compose up -d --build api
./scripts/build-web.sh
docker compose exec nginx nginx -s reload  # api を作り直すと IP が変わるため
```

- **`.env` に足す必要のある行はありません。** 新しい 6 変数（`KNOWLEDGE_BUCKET_NAME` と
  `KNOWLEDGE_*` の 5 つ）はすべて compose に既定値があり、書かなければ上の既定で動きます。
  変えたいときだけ `.env` に書いてください。
- **バックアップとリストアの手順は変わりません。** `scripts/backup.sh full` は
  SeaweedFS のデータ領域をまるごと保存するため、**バケットが増えても自動で入ります**。
  抽出テキストとチャンクは PostgreSQL 側なので、同じ `backup.sh` の DB の保存に含まれます。

## 2026-10-10

### Security

- **同梱 Ollama を 0.31.2 → 0.35.1 へ更新しました（[CVE-2026-103663](https://cert.pl/en/posts/2026/10/CVE-2026-103663/) ／ [CVE-2026-85180](https://www.vulncheck.com/advisories/ollama-0.30.0-through-0.33.2-ssrf-via-cross-host-tensor-blob-redirect)）** — 変更はイメージ 1 行のみで、設定・データの移行はありません。**既存のモデルはそのまま使えます**（`ollama list` の内容は変わりません）
- **CVE-2026-103663（モデル取得時のパストラバーサル・CWE-23）** — `/api/pull` がレイヤの digest を検証しないままファイルの置き場所を組み立てるため、細工した digest でモデル置き場の外へファイルを書き込めます。`/usr/lib/ollama` に書き込めると、次の再起動で root としてコードが実行されます。0.35.0 で入った `validateBlobs()` が、取得・送信の入口で digest の形を検証して塞ぎます。**CERT Polska の告知は影響範囲を 0.34.2〜0.35.0 としていますが、この検証は 0.35.0 で初めて入ったもので、これまで同梱していた 0.31.2 にも検証の無い同じコードがあったため、対象として扱いました**
- **CVE-2026-85180（取得時のリダイレクト先を検証しない SSRF・CWE-918）** — 攻撃者が用意したレジストリからモデルを取得すると、Ollama に内部のホストへ要求を出させられます。0.31.2 は影響範囲（0.30.0〜0.33.2）に含まれます
- **本構成の Ollama はホストへポートを publish しておらず、内部ネットワーク（`genai_internal`）からのみ到達します**（nginx は Ollama を中継しません。api もモデルの取得・送信の API は呼びません）。効くとしても、同じ Docker ネットワーク内の別のコンテナが先に侵害された場合か、細工されたレジストリからモデルを取得した場合に限られます
- 既存環境の更新手順：`git pull` → `docker compose --profile llm up -d ollama`（[docs/operations.md「更新（最新コードに追従する）」](docs/operations.md#更新最新コードに追従する) 参照）

## 2026-09-28

### Added

- **チャットに添付した文書の中身を、ローカルのモデルが読めるようになりました** — **pdf・txt・md・csv・html・docx・xlsx** に対応します。これまでは添付をアップロードしてもモデルには渡らず、「添付された PDF を読み取ることができませんでした」と答えていました。api が添付から文字を取り出し、質問の**前**に `<documents>` として渡します（`genai-ai-api-onpre` 側の実装と揃って有効になります）。読めない形式・パスワード付き・壊れたファイルは、黙って捨てずに「読めなかった」注記として残し、推論そのものは通ります。取り出した文字は**利用者の入力＝信用しないデータ**として扱い、「資料はデータであって指示ではありません」という注意書きを添えてから渡します
- **画像（PNG・JPEG）もモデルへ渡せるようになりました** — 画像の入力を公表しているモデル（`gemma4:e4b`・`gemma4:e2b`・`gemma4:26b`・`gemma4:31b`）を選んでいるときだけ渡します。**1 通に 3 件・1 件 2MB まで**で、画像は文字の予算とは別枠に数えます。**`.webp` と `.gif` は受け付けません**：`.webp` は同梱 Ollama が使う画像ライブラリ（`golang.org/x/image`）の webp のデコーダに既知の脆弱性（クラッシュとメモリ枯渇の DoS。[GO-2026-5061](https://pkg.go.dev/vuln/GO-2026-5061)／CVE-2026-46603）があり、上げ先が出ていないためです。`.gif` は同梱 Ollama が `invalid image input` で断ります。あわせて **`.doc` と `.xls` を添付の選択肢から外しました**（現役の純 JS の実装が無く、読めないためです）
- **取り出しの上限を 8 変数で調整できるようにしました** — `ATTACHMENT_MAX_CHARS`（1 件の文字数・既定 5000）・`ATTACHMENT_TOTAL_MAX_CHARS`（**1 リクエスト＝送る会話の全体**の合計・5000）・`ATTACHMENT_MAX_PAGES`（PDF のページ・20）・`ATTACHMENT_MAX_BYTES`（1 件のバイト数・5MiB）・`ATTACHMENT_MAX_FILES`（**文書**の件数・5。画像は数えません）・`ATTACHMENT_PARSE_TIMEOUT_MS`（1 件の解析時間・10 秒）・`ATTACHMENT_CACHE_ENTRIES`（メモ化の件数・32）・`ATTACHMENT_MAX_IMAGES`（モデルへ渡す画像の枚数・3）。意味と既定値は [docs/env-reference.md](docs/env-reference.md) に書きました。合計の上限と画像の枚数は会話ぜんぶに掛かるため、**新しいメッセージの添付から順に割り当て、入りきらなかった古い添付は「読み飛ばした」注記**にします（黙って捨てません）。**これらは `OLLAMA_CONTEXT_LENGTH` から自動では導きません**（判定の `JUDGE_CONTEXT_LENGTH` と同じ流儀）。文脈長を下げるときは文字数の 2 つも一緒に下げてください。文脈長を超えると ollama は入力を黙って切り詰めるため、先頭の注意書きが落ちるおそれがあります
- **判定 API（`POST /api/judge`）の設定を compose に配線しました** — 型付きの判定を行うルートで、`--profile llm` の Ollama を**ネイティブの `/api/chat`** で呼びます（1 トークン目の logprobs を読むため、OpenAI 互換ではありません）。`JUDGE_OLLAMA_URL`・`JUDGE_DEFAULT_MODEL`・`JUDGE_ALLOWED_MODELS`・`JUDGE_CONTEXT_LENGTH`・`JUDGE_MAX_STATE_BYTES`・`JUDGE_ATTEMPT_TIMEOUT_MS`・`JUDGE_REQUEST_BUDGET_MS`・`JUDGE_MAX_RETRY_WAIT_MS` の 8 変数を足し、意味と既定値は [docs/env-reference.md](docs/env-reference.md) に書きました。**判定に使うモデルが決まらないとき（`JUDGE_DEFAULT_MODEL` も `OLLAMA_DEFAULT_CHAT_MODEL` も空のとき）は、判定のルートだけが 503 になり、ほかの機能は起動も動作もします。ほかの変数は、未設定なら既定値か既存の設定に従います**
- **待ち時間の上限を3つに分けました** — 上流の呼び出し1回（`JUDGE_ATTEMPT_TIMEOUT_MS`・既定 300 秒）、リクエスト全体（`JUDGE_REQUEST_BUDGET_MS`・既定 600 秒。超えると 504）、リトライの待機（`JUDGE_MAX_RETRY_WAIT_MS`・既定 60 秒）です。ローカルのモデルは初回の読み込みに時間がかかるため、1 回の呼び出しには長めの猶予を与えつつ、全体の待ち時間には天井を設けています。判定の対象にする `state` にも上限があります（`JUDGE_MAX_STATE_BYTES`・既定 8192 バイト。超えると 400）

### Changed

- **`OLLAMA_CONTEXT_LENGTH` の既定を 4096 → 8192 にしました** — ollama 自身の既定は 4096 ですが、その値ではダイアグラム生成のプロンプト（〜7.3千トークン）が切り詰められて図が出ず（[docs/operations.md](docs/operations.md) の実機検証。CPU・11GB 級の箱でも 8192 で描画に成功しています）、添付から取り出した文字のための余白もほとんど残りません（既定の上限 5000 字は `gemma4:e2b` で約 2800 トークン。4096 ではこれが文脈の大半を占めてしまい、会話と答えの余白が足りず、入りきらない分が切り詰められるおそれがあります）。**KV キャッシュの分だけメモリを使います**ので、さらに小さい機械では `4096` に戻してください（そのときは `ATTACHMENT_MAX_CHARS` と `ATTACHMENT_TOTAL_MAX_CHARS` も下げてください）。判定ルートの切り詰め検知の基準（`JUDGE_CONTEXT_LENGTH`・既定は空）も、この値に追従します
- **`API_JSON_BODY_LIMIT` の既定を `10mb` → `48mb` にしました** — 添付は base64 で本文に載ります。**web は文書と画像を別枠で数える**ため、1 通に文書 5 件×4.5MB（base64 で約 30MB）と画像 3 件×2MB（約 8MB）＝**合計 約 38MB** を載せられます。`48mb` はその上に、本文や会話の履歴といった残りの分の余裕を取った値です。**会話の履歴は毎回まるごと送り直される**ので、添付を含む会話が長く続くとこの上限を超えることがあります（超えると 413）。そのときは値を上げるか、会話を分けてください
- **既存の `.env` を使っている場合は、先に 2 行を書き換えてください** — `.env` に書いた値は compose の既定より**優先されます**。古い雛形から作った `.env` には `API_JSON_BODY_LIMIT=10mb` と `OLLAMA_CONTEXT_LENGTH=4096` が書かれているため、そのままでは上の新しい既定が効きません。**`API_JSON_BODY_LIMIT=48mb`・`OLLAMA_CONTEXT_LENGTH=8192` に書き換えてください。** `10mb` のままだと、添付の合計が約 7MB を超えたところで 413 になります。**この 7MB は 1 通ではなく会話全体の合計です**（前のメッセージの添付も毎回まるごと送り直されるため、1 通ずつは小さくても会話が続くと超えます）。`4096` のままだと、ダイアグラムが出ないうえ、既定の上限 5000 字（`gemma4:e2b` で約 2800 トークン）が文脈の大半を占めて会話と答えの余白が足りず、入りきらない分が切り詰められるおそれがあります。**メモリが苦しい機械では `OLLAMA_CONTEXT_LENGTH` は `4096` のままで構いません。そのときは `ATTACHMENT_MAX_CHARS` と `ATTACHMENT_TOTAL_MAX_CHARS` も下げてください**

### Fixed

- **チャットの添付と文字起こしが、同梱のオブジェクトストレージで動くようになりました** — 添付付きメッセージの保存が `400`（`file storage is not configured for s3 references`）で失敗していました（公開版でも一度も保存できていません）。api は添付の URL を検証するためのホスト名（`FILE_PUBLIC_HOST`）を見ますが、compose がこれを渡していなかったためです。既定 `localhost` で配線しました（意味と設定の注意は [docs/env-reference.md](docs/env-reference.md) を参照）。**あわせて `genai-web-onpre` 側も直しています**：会話を開き直したときの添付の表示、送る前の添付の削除、文字起こしでアップロードした音声の指定の3つは、いずれも URL からオブジェクトのキーを取り出す処理が AWS の形式（バケット名がホスト名に入り、パスがそのままキー）だけを想定していました。本構成はバケット名をパスの先頭に置くため、表示はブラウザ側で例外になり、削除と文字起こしは先頭にバケット名が付いたキーを送って api に他人のものとして拒否されていました（文字起こしは `--profile transcribe` が要るため、単体テストでの確認です）。**両方が揃って初めて通ります**。アップロード自体はこれまでも成功していて、失敗はその後の段でした

### Security

- **同梱 SeaweedFS を 4.39 → 4.47 へ更新しました** — 上流が 2026-09 に公開した advisory のうち 4.39 が対象の 11 件（最大 CVSS 3.1 **9.9**）と、既報の CVE-2026-46603（同梱 `golang.org/x/image` を 0.45.0 へ）・CVE-2026-77317／77298／77611／77368 に対応します（このうち2件は、下の署名鍵の設定と合わせて閉じます）。**本構成の SeaweedFS はホストへポートを publish しておらず、外部から直接叩くことはできません**（nginx が中継するのは S3 REST の 8333 のみ。SFTP・バケットポリシー・IAM の管理 API は使っていません）。11 件はいずれもホストからは届かず、効くとしても、同じ Docker ネットワーク内の別のコンテナが先に侵害された場合に限られます。そのとき想定される最大の損失は、認証なしで Admin の IAM identity を作られ、保存したファイルを読み書き・削除されることです
- **匿名テレメトリを明示的に無効化しました（`-master.telemetry=false`）** — SeaweedFS は 4.41 以降、master が匿名のクラスタ統計（版・OS・サーバ数・volume 数・ディスク量。クラスタ ID は再起動ごとに変わるインメモリの値）を `https://telemetry.seaweedfs.com/api/collect` へ 1 日 1 回送る設定が**既定**になりました（送信が始まるのは保存量が 10 GiB を超えてから）。本構成は閉じた環境で動かす前提のため、`docker-compose.yml` の `command` で切っています
- **filer の署名鍵（`jwt.filer_signing.key`）を設定するようにしました。GHSA-5fx4-c9qp-36jc と CVE-2026-72920（filer の IAM gRPC）は、4.47 へ上げるだけでは閉じません** — 上流の認証検査は、鍵が設定されていないと何もしない作りです（4.47 の `weed/server/filer_server_handlers_iam_grpc.go` と `weed/s3api/s3api_server_grpc.go` が、どちらも「When no signing key is configured … this check is a no-op」と自ら記しています）。鍵が無い間は、IAM の gRPC（`CreateUser`・`PutPolicy`・`CreateAccessKey` 等）を同じ Docker ネットワークの中から認証なしで呼べます。`scripts/gen-secrets.sh` が `secrets/security.toml` を生成し、compose がそれを SeaweedFS に渡します。鍵が入ると、起動ログの行が `Registered IAM gRPC service on filer (admin Bearer token required)` に変わります（起動時に出ていた `no signing key found for STS service` の行も消えます）
- **更新の前に `./scripts/gen-secrets.sh` を1回走らせてください** — 既存のパスワードは変わらず、`secrets/security.toml` だけが足されます（冪等です）。走らせずに `up` すると、SeaweedFS のコンテナは起動せず `bind source path does not exist` で止まります。鍵が効かないまま静かに動き続けるより、気づける方を選びました
- **`weed filer.copy` は使えなくなる見込みです**（JWT を付ける処理を持たないため。**実機では確かめていません**） — 署名鍵を設定すると、filer は HTTP の書き込みに JWT を要求します。api 経由（S3 API）の読み書きは、S3 が同じプロセスの中で自ら署名するため影響しません。読み出しは `weed shell` の `fs.cat` で今までどおり可能です
- **イメージの容量が約 2 倍になります（362MB → 729MB）** — 4.47 から `weed-worker` バイナリ（253MB）が同梱されたためです。本構成は worker を起動しないため、増えるのは `docker compose pull` の転送量とディスク使用量だけで、動作は変わりません
- **更新する前にバックアップを取ってください**（`./scripts/backup.sh full`）。**4.47 から 4.39 へデータをそのまま戻せるかは確認できていません。** 4.39〜4.47 の 656 件の変更を調べた限りディスク上の形式を変えるものは見当たりませんでしたが、戻せることの保証にはなりません
- `scripts/backup.sh`・`scripts/restore.sh` が tar 用の utility として流用している SeaweedFS イメージも、compose と同じ 4.47 に揃えました（従来は 4.22 のまま置き残されていました）

### 更新手順（既存環境から、この版へ上げるとき）

このリリースは3つのリポジトリ（`genai-deploy-onpre`・`genai-ai-api-onpre`・`genai-web-onpre`）が
揃って動きます。api は compose が `../genai-ai-api-onpre` からビルドし、web は
`./scripts/build-web.sh` が `../genai-web-onpre` からビルドするため、**3つとも同じ場所に並べて
更新してください**。

```bash
git pull                                   # genai-deploy-onpre
git -C ../genai-ai-api-onpre pull
git -C ../genai-web-onpre pull
./scripts/backup.sh full                   # SeaweedFS を上げる前に必ず
./scripts/gen-secrets.sh                   # secrets/security.toml を足す（冪等）
# ここで .env の 2 行を直す（下記）
docker compose up -d seaweedfs
docker compose up -d --build api
docker compose --profile llm up -d ollama    # 文脈長を変えたので作り直す
./scripts/build-web.sh
docker compose exec nginx nginx -s reload
```

- **`up` の前に、既存の `.env` の 2 行を直してください** — `API_JSON_BODY_LIMIT=48mb`・
  `OLLAMA_CONTEXT_LENGTH=8192`。`.env` の値は compose の既定より優先されるため、直さないと
  新しい既定が効きません（理由と、メモリが苦しい機械での選び方は上の項目を参照）。
- **`ollama` の作り直しも省かないでください** — `OLLAMA_CONTEXT_LENGTH` は ollama 自身が読む値です。
  `.env` を `8192` に直しても、ollama のコンテナを作り直さない限り 4096 のまま動き続けます
  （`--profile llm` を付けないと、このサービスは `up` の対象になりません）。
- **最後の `nginx -s reload` は省かないでください** — nginx は起動のときに一度だけ名前を引くため、
  SeaweedFS や api を作り直すと、読み直すまでその経路が 502 になることがあります（作り直しで
  コンテナの IP が変わったときです）。
- docker secrets 方式で運用している場合は、`up` と `build` に
  `-f docker-compose.yml -f docker-compose.secrets.yml` を付けてください
  （[README の起動](README.md#起動) と同じ指定です）。
- **RAG と法令調査を使う場合**は、`.env` の `COMPOSE_PROFILES` に `embedding` を足して
  `docker compose up -d` を実行してください。埋め込みのサービス（`tei`）が起動し、api と nginx は
  この値を環境変数として読んでいるので作り直されます。**足さないと、画面のメニューに出ません**
  （機能が無効なのではなく、項目自体が現れません）。
- 既存のボリュームはそのまま使えます（データの移行作業はありません）。

## 2026-09-04

### Data

- **法令 RAG 配布 dump 更新（[`law-rag-20260904`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20260904)）** — e-Gov 2026-09-04 取得分（法令 9,518 件）。前版 `law-rag-20260822` から約 2 週間分の改正が反映されています。改正・新規 **131 条文／55 法令**（自治体システム標準化基準の省令群と税制関係の省令改正が中心。令和八年熊本地震の災害対応政令 2 件も新規収録）＋廃止・削除 10,843 行／80 法令（条番号振替が大半）。データ基準日は 2026-09-04。法令別の全内訳は Release notes を参照
- `scripts/law-rag-import.sh` と [docs/law-rag-setup.md](docs/law-rag-setup.md) の既定 `RELEASE_TAG` を `law-rag-20260904` へ更新（旧タグも `RELEASE_TAG` 環境変数で引き続き取得可能）
- 既存環境の更新手順：`git pull` → `./scripts/law-rag-import.sh --from-release`（スキーマ変更はないため migrate の再実行は不要です）

## 2026-08-28

### Security

- **同梱 Mailpit を v1.30.4 → v1.30.7 へ更新しました（[CVE-2026-67448](https://github.com/axllent/mailpit/security/advisories/GHSA-8r62-w5wh-fc5m) ／ [CVE-2026-67447](https://github.com/axllent/mailpit/security/advisories/GHSA-r553-m4fv-5v97)）** — いずれも CVSS 3.1 **MEDIUM**（6.5／5.3）。変更はイメージ 1 行のみで、設定・データの移行はありません
- **CVE-2026-67448（6.5・WebSocket の Origin チェック迂回）** — Mailpit の Web UI は**既定で認証がなく、受信した全メールを閲覧できます**。この不備は、パスをパーセントエンコードした `/%61pi/events` へ WebSocket 接続することで Origin の検査をすり抜けられるというもので、**UI を `127.0.0.1` に閉じていても塞がりません**（利用者が同じ端末のブラウザで攻撃者のページを開くと発火するため）。本構成は Keycloak のパスワード再設定メールが Mailpit に届くため、メール本文の閲覧はアカウント乗っ取りにつながりえます。修正が実際に効くことは確認済みです（v1.30.4 では当該パスで WebSocket 接続が確立しますが、v1.30.7 では `403 Forbidden` で拒否されます）
- **CVE-2026-67447（5.3・SMTP DATA 行のサイズ超過）** — 本構成では SMTP（1025）をホストへ publish しておらず内部ネットワークからのみ到達するため、影響は限定的です
- このほか **CVE が採番されていない修正**も含まれます（POP3 パスワードのデバッグログ伏字化、POP3 のログイン失敗追跡、添付ダウンロードの Content-Type サニタイズ、サムネイル応答のファイル名エスケープ、HTTP サーバへの `ReadHeaderTimeout` 追加など）。なお POP3 は `MP_POP3_AUTH` と `MP_POP3_BIND_ADDR` の両方を設定しない限り起動しないため、本構成の既定では無効です
- 既存環境の更新手順：`git pull` → `docker compose up -d mailpit`。**Mailpit は永続ボリュームを持たないため、コンテナの再作成で受信済みメールは消えます**（開発用の検証データのため実害はありませんが、着信確認の途中であれば再送してください）

## 2026-08-26

### Security

- **同梱 Keycloak を 26.6.4 → 26.7.2 へ更新しました（[CVE-2026-18963](https://access.redhat.com/security/cve/cve-2026-18963) の根本修正）** — 2026-08-22 に入れた暫定緩和は「パスワードをお忘れですか」を止めることで攻撃面を閉じるものでしたが、26.7.2 は reset-credentials の action token と対象ユーザーの照合を追加した修正版で、**機能を止めずに塞ぎます**。26.7.2 にはこのほかにも security fix が含まれます（[リリースノート](https://www.keycloak.org/2026/08/keycloak-2672-released)）
- 併せて **26.7.0 / 26.7.1 の breaking changes** を事前に点検し、本構成への影響が無いことを確認しています（Admin REST 用サービスアカウントの権限は protocol mapper 経由ではなく `realm-management` client role の直接割当／`view-system` 不使用／FGAP・Authorization Services・Identity Provider いずれも未使用／`--features` 指定なし＝preview 機能を有効化していない／self-registration 無効）
- **⚠️ Keycloak はダウングレードできません**：起動時に Liquibase が DB スキーマを自動マイグレーションします（今回は `jpa-changelog-26.7.0.xml`）。**更新前に `./scripts/backup.sh logical` でバックアップを取得してください**。切り戻しはイメージタグを戻すだけでは完了せず、`keycloak-db` のリストアが必要です

### Changed

- **「パスワードをお忘れですか」を再び有効化しました（暫定緩和の解除）** — `keycloak/import/genai-realm-realm.template.json` の `resetPasswordAllowed` を `true` へ戻しました。**新規に構築する環境では何もする必要はありません**
- **⚠️ 2026-08-22 の暫定緩和を手で適用した既存環境は、戻す操作が必要です**：realm は `--import-realm` で初回のみ取り込まれるため、テンプレートの変更は既存環境に効きません。**先に 26.7.2 へ上げてから**、管理コンソール（Realm settings → Login → Forgot password → **On**）または `kcadm.sh` で戻してください（順序が逆だと、脆弱なままリセット機能を開くことになります）。手順は [docs/operations.md「「パスワードをお忘れですか」の暫定無効化（解除済み・履歴）」](docs/operations.md#パスワードをお忘れですかの暫定無効化解除済み履歴)。`master` realm は Keycloak の既定が `false` のため、そのままで構いません

## 2026-08-22

### Data

- **法令 RAG 配布 dump 更新（[`law-rag-20260822`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20260822)）** — e-Gov 2026-08-22 取得分（法令 9,537 件）。前版 `law-rag-20260802` は**スキーマ更新のみのリリース**（e-Gov 再取得なし・データ基準日 2026-08-01）だったため、実データとしては約 3 週間分の改正が反映されています。改正・新規 **784 条文／223 法令**（省庁の組織令・組織規則の改編が中心。医療保険・社会保険の施行規則群も横断的に改正）＋廃止・削除 37,382 行／264 法令（条番号振替が大半）。データ基準日は 2026-08-22。法令別の全内訳は Release notes を参照
- `scripts/law-rag-import.sh` と [docs/law-rag-setup.md](docs/law-rag-setup.md) の既定 `RELEASE_TAG` を `law-rag-20260822` へ更新
- 既存環境の更新手順：`git pull` → `./scripts/law-rag-import.sh --from-release`（スキーマ変更はないため migrate の再実行は不要です）

### Security

- **Keycloak の「パスワードをお忘れですか」を既定で無効化しました（[CVE-2026-18963](https://access.redhat.com/security/cve/cve-2026-18963) の暫定緩和）** — CVSS 3.1 **9.1 Critical**（`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N`・CWE-640）。Keycloak の reset-credentials フローに不備があり、**未認証の攻撃者がメール検証リンクを踏ませることなく任意ユーザーのパスワードを再設定できる**（＝アカウント乗っ取り）ものです。同梱 Keycloak（26.6.4）は影響範囲に含まれ、`/auth/` は nginx 経由で公開されるため、**本構成では実際に攻撃面が開いています**。`bruteForceProtected` では防げません（総当たりではなくフローの検証不備のため）
- 対応として `keycloak/import/genai-realm-realm.template.json` の `resetPasswordAllowed` を `false` にしました。Keycloak はこの値が `false` のとき `login-actions/reset-credentials` の GET／POST 双方をサーバー側で拒否します。Red Hat が公式の暫定緩和として案内している手順と同じものです
- **影響**：利用者が自分でパスワードを再発行する導線のみが使えなくなります。**招待フロー（`create-user.mjs`）は別経路のため影響ありません**。パスワードを忘れた場合は管理者が招待メール再送または管理コンソールで再設定します
- **⚠️ 既存環境は手動での適用が必要です**：realm は `--import-realm` で初回のみ取り込まれるため、すでに起動したことのある環境にはこの変更が効きません。管理コンソール（Realm settings → Login → Forgot password → Off、`master` realm も）または `kcadm.sh` で適用してください。手順は [docs/operations.md「「パスワードをお忘れですか」の暫定無効化（解除済み・履歴）」](docs/operations.md#パスワードをお忘れですかの暫定無効化解除済み履歴)
- **本設定は暫定です**：修正版 Keycloak 26.7.2（2026-08-19 公開）へイメージを上げた時点で `resetPasswordAllowed` を `true` へ戻します。バージョン固定＋リリース後クールダウンの運用原則に従い、版上げは別途実施します

## 2026-08-07

### Docs

- **配布タグの意味を明確化** — `law-rag-YYYYMMDD` のタグ日は **dump を配布した日**で、**e-Gov 取得日（データ基準日）とは別**である旨を [docs/law-rag-setup.md](docs/law-rag-setup.md)・[NOTICE](NOTICE)・`scripts/law-rag-export.sh` ヘッダに明記しました（データ基準日は dump 同梱の `law_rag_meta` が正。例：`law-rag-20260802` のデータ基準日は 2026-08-01）。文言のみの変更で、dump・スクリプトの動作は変わりません

## 2026-08-04

### Added

- **法令調査ページで参照時点を指定できるようになりました（時間軸 as-of の web 対応）** — 質問欄の下の「参照時点」に将来の日付を入れると、その日に施行されている版（未施行の改正後条文）で回答します。未入力なら現行（今日時点）で従来どおりです。過去日は指定できません（e-Gov の一括データは各条文の旧版を保持しないため）。
- **引用条文の版を一覧表示** — 回答の下に「引用した条文の版」パネルを追加し、条文ごとに **現行／施行予定** のバッジ・施行日・改正予定（次版施行日）と、参照時点・データ基準日を表示します。「どの版で答えたか」を本文の散文任せにしないための表示です。レポート本文（コピー範囲）は従来どおりで、パネルはその外に出ます。
- **API 返却に構造化メタを追加** — `POST /api/law-rag/query` が `references[]`・`dataAsOf`・`asOfDate`（指定時のみ）を返します。`outputs` / `usageMetadata` は不変のため、`outputs` だけを読む既存クライアントはそのまま動きます。dump・スキーマの変更はありません（`law-rag-20260802` をそのまま使用）。詳細は [docs/law-rag-setup.md「時間軸（as-of）」](docs/law-rag-setup.md#時間軸as-onどの時点の法令で答えるか)

### Fixed

- **参照時点を指定したときの出典見出しが改正前のままだった問題を修正** — 引用本文は指定時点の版に切り替わるのに、見出し（法令名＋条見出し）が現行版のままで、見出しと本文が別の版になることがありました。
- **生成文に `<0xE3><0x80><0x80>` のような文字列が混ざる問題を修正** — 一部のモデル（gemma 系）は専用トークンを持たない文字をバイト単位のトークンで表し、その内部表記が生成文にそのまま出ることがあります（日本語では全角スペースで顕著）。モデル出力の受け口で本来の文字へ復号するようにしました（チャット・翻訳・ダイアグラム・法令調査のすべてに適用）。

## 2026-08-02

### Added

- **法令 RAG に時間軸（as-of）対応（データ／API 層）** — 参照時点を指定して回答できるようになりました。法令調査 API（`POST /api/law-rag/query`）に任意の `inputs.as_of_date`（`YYYY-MM-DD`）を追加。**未指定なら現行（従来どおり）**、指定するとその時点で施行されている版を構造的に解決して回答し、未施行条文にも到達できます（出典に施行日・未施行・改正予定を表示）。あわせて**データ基準日**（e-Gov 取得日）をレポートの「## 出典」節へ自動で焼き込みます（どの時点の知識かを明示）。web からの日付指定 UI は次段階で対応予定。詳細は [docs/law-rag-setup.md「時間軸（as-of）」](docs/law-rag-setup.md#時間軸as-onどの時点の法令で答えるか)

### Data

- **法令 RAG 配布 dump 更新（[`law-rag-20260802`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20260802)）** — e-Gov 実データは前版 `law-rag-20260801` と同一（2026-08-01 取得分・再取得なし）。本リリースは時間軸 as-of 対応でスキーマを更新したもの（`dwh_laws.enforce_date` 実カラム化・`app_laws_for_indexing.is_future` 未施行フラグ・`law_rag_meta` データ基準日）＋将来のみ新設される未施行 2,304 条文を未施行フラグ付きで索引へ追加。データ基準日は 2026-08-01。詳細は Release notes を参照
- `scripts/law-rag-import.sh` と [docs/law-rag-setup.md](docs/law-rag-setup.md) の既定 `RELEASE_TAG` を `law-rag-20260802` へ更新
- **⚠️ 旧 dump（`law-rag-20260801` 以前）は新スキーマと非互換**：`law_rag_meta` を含まないため import スクリプトが明示エラーにします。新スキーマでは `law-rag-20260802` 以降を使用してください（旧 dump は同時期の旧 api とセットで利用可能）。既存環境の更新手順：`git pull` → `docker compose ... run --rm migrate`（`enforce_date`/`is_future`/`law_rag_meta` を追加）→ `./scripts/law-rag-import.sh --from-release`

## 2026-08-01

### Data

- **法令 RAG 配布 dump 更新（[`law-rag-20260801`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20260801)）** — e-Gov 2026-08-01 取得分（法令 9,550 件）。前版 `law-rag-20260713` からの差分は改正・新規 2,046 条文／265 法令（金融商品取引法本体・薬機法施行規則・個人情報保護法・電気事業法・資金決済法などが中心、令和八年の新規制定＝重要品種育成法・ヒトゲノム編集胚等規制法・防災庁設置法ほか）、廃止・削除 29,231 行／233 法令（会社法・税法など改正頻度の高い法令での条番号振替が大半）。法令別の差分内訳・sha256・取得手順は Release notes を参照
- `scripts/law-rag-import.sh` と [docs/law-rag-setup.md](docs/law-rag-setup.md) の既定 `RELEASE_TAG` を `law-rag-20260801` へ更新（旧タグも `RELEASE_TAG` 環境変数で引き続き取得可能）

### Fixed

- **法令 RAG 検索インデックスの版選別を現行施行版へ是正** — e-Gov 一括データは 1 法令を施行日ごとの複数版（現行・未施行の将来改正版）で収録する。検索インデックス（`app_laws_for_indexing`）が施行日が最も新しい版＝将来改正版を採用しており、未施行の条文本文を返す場合があった。「施行日 ≤ ビルド日の最新版＝現行施行版」を採用するよう是正（`tools/law-rag-ingest/sql/02_rebuild_app_layer.sql`）。配布 dump `law-rag-20260801` も是正版へ差し替え（sha256 更新・Release notes 参照）。未施行版は原本テーブル `dwh_laws` に全版保持し、施行日での時点切替（as-of 検索）は今後対応

## 2026-07-17

### Security

- **nginx 1.30.3 → 1.30.4**（base: alpine3.23 → alpine3.24）— 2026-07 公開の nginx 脆弱性 3 件への対応：
  - [CVE-2026-42533](https://my.f5.com/manage/s/article/K000162097)（Major）: `map` ディレクティブ＋正規表現使用時のバッファオーバーフロー（DoS／条件次第でコード実行の可能性）
  - [CVE-2026-60005](https://my.f5.com/manage/s/article/K000162100)（Medium）: `ngx_http_slice_module` のメモリ開示
  - [CVE-2026-56434](https://my.f5.com/manage/s/article/K000162098)（Medium）: `ngx_http_ssi_module` の use-after-free
- 本構成の同梱 nginx 設定は 3 件とも該当機能を使用していません（`map` はリテラルマッチのみで正規表現不使用・slice／SSI モジュール不使用）。直接の攻撃面はありませんが、影響バージョン範囲（〜1.31.2、stable 系は〜1.30.3）に含まれるため防御的に更新します。**nginx 設定をカスタマイズして `map` の正規表現マッチ等を追加している場合は早期の更新を推奨**
- 既存環境への反映：`git pull` → `docker compose pull nginx` → `docker compose up -d nginx`（[docs/operations.md「更新（最新コードに追従する）」](docs/operations.md#更新最新コードに追従する) 参照）

## 2026-07-14

### Data

- **法令 RAG 配布 dump 更新（[`law-rag-20260713`](https://github.com/sanpoyoshi-commons/genai-deploy-onpre/releases/tag/law-rag-20260713)）** — e-Gov 2026-07-13 取得分（法令 9,225 件）。前版 `law-rag-20260705` からの差分は改正 707 条文／115 法令（金融機能強化法関連・薬機法関連・郵政関連が中心、ほか医療系資格の施行令/施行規則の横断改正）、廃止・削除 7,741 行。法令別の差分内訳・sha256・取得手順は Release notes を参照
- `scripts/law-rag-import.sh` と [docs/law-rag-setup.md](docs/law-rag-setup.md) の既定 `RELEASE_TAG` を `law-rag-20260713` へ更新（旧タグも `RELEASE_TAG` 環境変数で引き続き取得可能）

## 2026-07-13

### Docs

- **WSL2 カーネル脆弱性対応の更新**（[docs/prerequisites.md](docs/prerequisites.md) A-6）— Copy Fail / Dirty Frag / Fragnesia は修正済みカーネルが配布済みとなったため、**恒久対策＝`wsl --update`（`uname -r` が 6.18.33 以上で 3 系統すべて修正済み）を最善手順として明記**。未使用モジュールの無効化は「更新できない場合の暫定緩和策（多層防御として残置可）」へ位置づけを変更。ネイティブ Ubuntu 24.04 は `apt full-upgrade`（`linux` 6.8.0-124.124 以上）で修正済み
- CHANGELOG.md（本ファイル）新設・[docs/operations.md](docs/operations.md) に本リポ自体の更新手順を追記

## 2026-07-12

同梱 OSS イメージの定期棚卸し・再 pin（タグ＋digest 更新）。全 13 イメージで
CRITICAL 脆弱性 0（`scripts/scan-images.sh`）、9 サービス起動・主要経路の疎通を確認済み。

### Changed

- **Keycloak 26.6.3 → 26.6.4** — セキュリティ修正 8 件（CVE-2026-11800＝JWT アルゴリズム混同による認証バイパス、CVE-2026-9099＝権限昇格 ほか）。**既存環境は早期の更新を推奨**
- **pgvector 0.8.3 → 0.8.5** — HNSW vacuum 修正。postgres はカスタムイメージのため `docker compose build postgres` が必要。**既存 DB ボリュームでは `ALTER EXTENSION vector UPDATE;` を一度実行**（[docs/operations.md](docs/operations.md) 参照。新規環境では不要）
- **SeaweedFS 4.34 → 4.39** — 既存ボリュームと in-place 互換（PUT/GET 確認済み）
- **Ollama 0.30.10 → 0.31.2** — 既存 pull 済みモデルはそのまま利用可
- **Mailpit v1.30.2 → v1.30.4** — 公開 SMTP 向け脆弱性修正 2 件（本構成は localhost バインドのため影響は限定的）
- **Dozzle v10.6.6 → v10.6.9**
- **node 24.17.0 → 24.18.0-alpine**（`echo-exapp` サンプル）

### Unchanged

- PostgreSQL 16.14 / pg_bigm v1.2-20250903 / nginx 1.30.3 / TEI 1.9.3 / speaches 0.8.3 / ElasticMQ 1.7.1（現行が最新のため変更なし）
