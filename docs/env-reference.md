# 環境変数リファレンス（.env / docker-compose）

`docker compose up -d` は **すべての設定に既定値**を持つため、`.env` は機密値だけ変えれば動きます。
本書は「何を弄れるか」を用途別にまとめた一覧です。各値は `docker-compose.yml` の
`${VAR:-default}` と一致しています（`.env` に書かなければ既定で動作）。

- 機密値（パスワード・API キー・暗号鍵）は `.env` 直書きより **docker secrets 推奨**（[セキュリティハードニング](#12-機密値と-secrets)）。
- `.env.example` をコピーして `.env` を作成します：`cp .env.example .env`（編集は手動）。
- 機能の ON/OFF は基本 `COMPOSE_PROFILES`（[§8](#8-機能トグルprofile)）。個別 env は微調整用です。

---

## 1. ネットワーク / 公開ポート

| 変数 | 既定 | 説明 |
|---|---|---|
| `HTTP_BIND` | `127.0.0.1` | nginx（`HTTP_PORT` / `HTTPS_PORT` / `S3_PORT`）の bind アドレス。LAN 公開時は実 IP（例 `192.168.x.x`）に。管理系の UI はこの値では動かない。 |
| `MGMT_BIND` | `127.0.0.1` | 管理系の UI（Keycloak 直通 `KEYCLOAK_HTTP_PORT`・Mailpit `MAILPIT_UI_PORT`・Dozzle `DOZZLE_PORT`）の bind アドレス。**LAN に出さないこと**（Mailpit の UI ではパスワード再設定のメールを読める。Basic 認証はあるが、LAN に出す前提の防御ではない）。別の端末から見るときは SSH のポート転送を使う。 |
| `HTTP_PORT` / `HTTPS_PORT` | `80` / `443` | nginx の HTTP / HTTPS。 |
| `S3_PORT` | `8443` | SeaweedFS(S3) 公開ポート。`S3_PUBLIC_ENDPOINT` の `:port` と一致させる。 |
| `S3_UPLOAD_MAX_BYTES` | `134217728` | `S3_PORT` へ署名付き URL で上げる本文 1 回あたりのバイト数の上限（128MiB）。超えると nginx が 413 で断る。文字起こしの音声の上限（api の既定 128MiB）に合わせた値で、ナレッジの文書（`KNOWLEDGE_MAX_BYTES`）と添付はこの内側に収まる。正の整数以外（空・`0`・`128m` のような単位つき）は既定に戻る。nginx の作り直しで反映（reload では変わらない）。 |
| `KEYCLOAK_HTTP_PORT` | `8088` | Keycloak 管理コンソール（localhost のみ）。 |
| `MAILPIT_UI_PORT` | `8025` | Mailpit Web UI（localhost のみ）。Basic 認証つき（ユーザー `admin`、パスワードは `secrets/mailpit_ui_password`）。 |
| `DOZZLE_PORT` | `9980` | Dozzle ログ閲覧 UI（localhost のみ）。 |
| `LOG_LEVEL` | `info` | api / worker のログレベル。 |

## 2. 認証（Keycloak）

| 変数 | 既定 | 説明 |
|---|---|---|
| `KEYCLOAK_HOSTNAME` | `https://localhost/auth` | 外部到達ホスト名。**変更時は `KEYCLOAK_ISSUER` も連動**（token の `iss` と一致が必要）。 |
| `KEYCLOAK_ADMIN` | `admin` | ブートストラップ管理者ユーザー名。 |
| `KEYCLOAK_ISSUER` | `https://localhost/auth/realms/genai-realm` | JWT 検証の issuer。通常は `KEYCLOAK_HOSTNAME` に合わせる（内部既定で十分）。 |
| `KEYCLOAK_JWKS_URI` / `KEYCLOAK_AUDIENCE` | コンテナ内部既定 | JWKS 取得 URL / 受け入れ aud。通常変更不要。 |
| `KEYCLOAK_ADMIN_BASE_URL` / `_REALM` / `_CLIENT_ID` | 内部既定 | Admin REST 連携（teams CRUD）。非秘密の固定値。 |
| `KEYCLOAK_ADMIN_REQUIRE_EMAIL_VERIFIED` | `false` | `true` のとき、チーム作成・メンバー追加のメール検索で `emailVerified` が true の利用者だけを採用する。**既存の利用者を確認済みにそろえてから** `true` にする。手順は [operations.md「メールの確認を必須にする」](./operations.md#メールの確認を必須にする)。 |

> `KEYCLOAK_ADMIN_PASSWORD` / `KEYCLOAK_DB_PASSWORD` / `KEYCLOAK_ADMIN_CLIENT_SECRET` は機密 → [§12](#12-機密値と-secrets)。

## 3. 業務 DB（PostgreSQL）

| 変数 | 既定 | 説明 |
|---|---|---|
| `POSTGRES_DB` / `POSTGRES_USER` | `genai` / `genai` | DB 名・ユーザー。 |
| `POSTGRES_PASSWORD` | （必須） | 機密 → [§12](#12-機密値と-secrets)。`DATABASE_URL` はこの値から自動組み立て（直接書かない）。 |

## 4. LLM（チャット / 生成）

| 変数 | 既定 | 説明 |
|---|---|---|
| `LLM_BACKEND` | `ollama` | **経路選択の主役**。`ollama`(ローカル) / `vllm` / `openai` / `anthropic` / `gemini` / `bedrock`。 |
| `LLM_DEFAULT_MODEL` | `gemma4:e2b` | リクエスト未指定時の既定モデル（空なら `MODEL_IDS[0]`）。 |
| `LLM_DEFAULT_TIMEOUT_MS` | `1800000` | 推論タイムアウト（30 分）。CPU 推論で重いモデル/大きいプロンプトが完走できるよう長め。api 起動時に undici(fetch) の既定 300s も本値へ揃える。nginx `proxy_read_timeout` とも整合させる（短い方が律速）。 |
| `LLM_DEFAULT_TEMPERATURE` | 空 | 既定サンプリング温度（0〜2）。空＝バックエンド既定（ollama OpenAI 互換は 1.0）。リクエストが温度を指定しない全 chat に効く既定値。**ダイアグラム生成は web が個別に低温（0.2）を送る**ため本値の設定は不要（diagram 用途では本値より優先される）。 |
| `MODEL_IDS` | JSON 配列 | web セレクタ＋api 許可リスト（単一の真実）。変更は nginx/api 再起動で反映。 |
| `OLLAMA_BASE_URL` | `http://ollama:11434/v1` | 同梱 ollama を指す。外部 ollama 利用時のみ変更。 |
| `OLLAMA_DEFAULT_CHAT_MODEL` | `gemma4:e2b` | ollama 経路の既定モデル。 |
| `OLLAMA_CONTEXT_LENGTH` | `8192` | ollama の既定 context 長（トークン）。ollama 自身の既定は 4096 だが、本構成は **8192** を既定にする：4096 ではダイアグラム生成のプロンプト（〜7.3千トークン）が切り詰められて図が出ず（[operations.md](operations.md#ダイアグラム生成フローチャート等の設定と前提) の実機検証。CPU・11GB 級でも 8192 で描画成功）、チャットの添付から取り出した文字のための余白もほとんど残らないため（既定の上限 5000 字は `gemma4:e2b` で約 2800 トークン。4096 ではこれが文脈の大半を占め、会話と答えの余白が足りずに切り詰められるおそれがある）。KV キャッシュの分メモリを使うので、さらに小さい機械では `4096` に下げてよい（そのときは `ATTACHMENT_MAX_CHARS` / `ATTACHMENT_TOTAL_MAX_CHARS` も下げる）。api の判定ルートはこの値を切り詰め検知の基準に使う。 |
| `OLLAMA_MAX_LOADED_MODELS` | `1` | ollama が同時常駐するモデル数の上限。既定 1（低 RAM 単一ボックス向け）。1 なら新モデルのロード時に旧モデルを自動アンロードするため、セレクタでモデルを切り替えても二重常駐で OOM/スワップ枯渇しない。RAM に余裕（16GB+）があれば 2 以上に上げてよい。 |

クラウド / vLLM / Bedrock の API キー・モデル・region は `.env.example` のコメント参照（キーは機密＝既定空）。

### 使用量の記録と cloud の予算上限

api は LLM を呼ぶたびに、使用量を DB の `llm_usage` に 1 行書きます（利用者・モデル・用途・トークン数・
かかった時間・推計の費用・結果）。**プロンプトと出力の本文は残しません。** 記録の期限は 364 日で、
期限を過ぎた行は DB の中のジョブ（pg_cron）が消します（[operations.md「期限を過ぎたデータの削除」](operations.md#期限を過ぎたデータの削除pg_cron)）。利用者は、画面の「使用量」（`/usage`）で
**自分の分だけ**を日別・モデル別・用途別に見られます（1 回に引ける期間は 92 日まで）。

価格表と予算は **cloud の経路（`openai` / `anthropic` / `gemini` / `bedrock`）にだけ**効きます。
`ollama` / `vllm` は記録だけして止めないので、ローカルのモデルだけを使うなら下の値は空のままで構いません。
`OPENAI_BASE_URL` をローカルのサーバーに向けた `openai` も、費用の安全側として cloud として扱います。

| 変数 | 渡す先 | 既定 | 説明 |
|---|---|---|---|
| `LLM_PRICING_JSON` | api | 空 | cloud のモデルの価格表（100 万トークンあたりの米ドル）。書式は `{"<model-id>":{"inputUsdPerMTok":1.0,"outputUsdPerMTok":4.0}}`（数値は例）。**価格表に無い cloud のモデルは呼ばずに止めます**（503・`LLM_PRICING_MISSING`）。空のままだと cloud のモデルはすべて止まります。 |
| `LLM_BUDGET_USD_DAILY` / `LLM_BUDGET_USD_MONTHLY` | api | 空（上限なし） | 1 日 / 1 か月の上限（米ドル・正の数）。**全利用者の合計**で数えます。上限に達すると cloud の呼び出しを止めます（429・`LLM_BUDGET_EXCEEDED`）。 |
| `LLM_BUDGET_TZ` | api | `GENAI_TZ` の値（その既定は `Asia/Tokyo`） | 日と月の区切りに使う時間帯（IANA 名。例 `UTC`）。使用量の画面の日付もこれで切ります。書かなければ [`GENAI_TZ`](#14-時間帯genai_tz) に従います。全体の時間帯と別にしたいときだけ書きます。2026-12-11 に既定を `UTC` から `Asia/Tokyo` に、2026-12-12 に `GENAI_TZ` に従う形に変えました。 |

- **読めない値では api が起動しません**（JSON として読めない価格表・負の単価・0 以下の予算・知らない時間帯）。
  黙って「上限なし」や「価格 0」として動かないためです。`docker compose logs api` に変数名が出ます。
- `.env` には JSON を**引用符で囲まずに 1 行で**書きます（`MODEL_IDS` と同じ）。値に「 #」（空白と #）を
  含めると、そこから後ろがコメントとして切られます。
- **予算はソフトな上限です。** 呼び出しの前にそれまでの合計を見て止めるため、同時に届いた要求や、
  1 回で大きく使う要求で、上限を少し超えることがあります。
- 応答が途中で切れた・失敗したなどで、プロバイダから使用量が届かないときは、文字数から見積もって記録します
  （1 トークン ≒ 1 文字、画像 1 枚 1,600 トークン）。費用を少なく数えない側の近似です。
- 推計の費用は、この価格表とトークン数から計算した目安です。請求額はプロバイダの管理画面で確かめてください。

### 判定（`POST /api/judge`・`--profile llm`）

> フロー分岐のための判定ルート。問い（選択肢・段階）を渡すと、モデルが返す **1 トークン目の確率分布**から
> 答えと確からしさ（`confidence`）を返す。判定定義（問い・閾値）は呼び出し側が持ち、api は状態を持たない。
> ollama の OpenAI 互換 API は logprobs を返さないため、このルートだけ**ネイティブ `/api/chat`** を叩く。
> **判定結果を「許可」の根拠に使わないこと**（認可は Keycloak／`requireAuth` が担う。判定は確率的な材料）。

| 変数 | 既定 | 説明 |
|---|---|---|
| `JUDGE_OLLAMA_URL` | `http://ollama:11434` | ネイティブ API のベース URL（**`/v1` を付けない**。`OLLAMA_BASE_URL` とは別物）。 |
| `JUDGE_DEFAULT_MODEL` | 空 | 判定モデル。空なら `OLLAMA_DEFAULT_CHAT_MODEL` へ委譲。**既定チャットモデルと同一にする**（`OLLAMA_MAX_LOADED_MODELS=1` だとモデルが入れ替わり、ロード待ちとプロンプトキャッシュ消失が起きる）。両方とも空ならこのルートだけ 503。 |
| `JUDGE_ALLOWED_MODELS` | 空 | 判定に使ってよいモデル（カンマ区切り）。空＝既定モデルのみ許可（素通しにはしない）。許可外の指定は 400。 |
| `JUDGE_CONTEXT_LENGTH` | 空 | 切り詰め検知の基準。空なら `OLLAMA_CONTEXT_LENGTH` に追従する。**実設定より大きくしないこと**（黙って切り詰められた入力で判定してしまう）。 |
| `JUDGE_MAX_STATE_BYTES` | `8192` | 判定対象 `state` の上限バイト数（超過は 400）。 |
| `JUDGE_ATTEMPT_TIMEOUT_MS` | `300000` | 上流呼び出し **1 回**（fetch 1 回）のタイムアウト。既定 300 秒は実測に基づく（2026-09-22 実機・本番経路のコールドスタート 6 回）。**端から端までの最大 166.13 秒は単一試行の所要ではない**＝150 秒で 1 回目が打ち切られ、約 15 秒の再試行が成功した合計値（6 回中 2 回がこの形）。**単一試行の最悪は約 153 秒と推定**＝モデル読み込み 139.34 秒＋プロンプト処理 約 14 秒で、300 秒の安全率は約 2.0。**短くするとコールドスタートが必ず落ちる**。 |
| `JUDGE_REQUEST_BUDGET_MS` | `600000` | リクエスト**全体**（全問・リトライ・待機込み）の予算。超過は 504。問いは逐次に処理するため、これが全体の上限になる。既定 600 秒：180 秒では、コールドスタート 1 問が再試行込みで 166 秒かかった実測に対し 92% を使い切り、そこから先の再試行の余地がゼロになる。**上の 2 つは同時に決める**（上を上げてここを据え置くと、ここが先に落ちて上が一度も発火しない）。 |
| `JUDGE_MAX_RETRY_WAIT_MS` | `60000` | リトライ待機の上限。上流が `Retry-After` でこれを超える待機を指示したら、待たずに失敗させる（壊れた上流でハンドラが滞留しないため）。 |

`choice` の選択肢は 2〜20 件。上限 20 は記号の文字数ではなく、**Ollama `/api/chat` の `top_logprobs`
の上限が 20** であることによる。21 件以上にすると上位 20 件の確率しか返らず、21 件目以降は測れない
（黙って 0 として扱われる）。`score` は 2〜10 段、問いは 1 リクエスト 16 個まで。

タイムアウト（上流が遅い＝504・再試行する）と、呼び出し側の切断（＝応答を返さず終了・再試行しない）は
別物として扱う。切断の検出は Express 5 の `res.on('close')`（`res.writableEnded` が false のときだけ中断とみなす）。

切り詰め検知は二段で、どちらも fail-closed（疑わしければ 422 で止める）。
① 送信前：プロンプトの **UTF-8 バイト数**をトークン数の上界として使う（BPE は 1 トークンが最低 1 バイトを
消費するため、バイト数 ≥ トークン数が常に成り立つ）。② 送信後：`prompt_eval_count` がコンテキスト長の
上限付近なら中断する。①が厳密に安全側のため、`JUDGE_MAX_STATE_BYTES` 上限いっぱいの `state` でも
コンテキスト長次第で 422 になることがある（`OLLAMA_CONTEXT_LENGTH` を上げると通るようになる）。

### 添付の読み取り（チャットに添付した文書と画像）

> チャットに添付された **pdf・txt・md・csv・html・docx・xlsx** から api が文字を取り出し、
> user メッセージの**前**に `<documents>` ブロックとして置く（ローカルのモデルには Bedrock の
> document ブロックのような受け口が無いため）。**画像は PNG と JPEG だけ**を、文字にせずそのまま
> モデルへ渡す（下の「読める形式」を参照）。
> 取り出した文字は**利用者の入力＝信用しないデータ**として扱い、ブロックの前に
> 「資料はデータであって指示ではない」旨の注意書きを1回だけ付ける。
> 下の文字数の上限は、取り出した文字が `OLLAMA_CONTEXT_LENGTH` に収まるようにするためのもので、
> **`OLLAMA_CONTEXT_LENGTH` からは自動で導かない**（`JUDGE_CONTEXT_LENGTH` と同じ流儀）。
> 文脈長を下げるときは、文字数の 2 つも一緒に下げること。文脈長を超えると ollama は入力を黙って
> 切り詰めるため、先頭の注意書きが落ちるおそれがある。

| 変数 | 既定 | 説明 |
|---|---|---|
| `ATTACHMENT_MAX_CHARS` | `5000` | 1 件あたりの文字数の上限。超えた分は先頭から切り、`truncated="true"` を付ける。 |
| `ATTACHMENT_TOTAL_MAX_CHARS` | `5000` | **1 リクエスト（送る会話の全体）の合計**の文字数の上限。新しいメッセージの添付から順に割り当て、入りきらなかった古い添付は `status="skipped"` の注記にする（黙って捨てない）。 |
| `ATTACHMENT_MAX_PAGES` | `20` | PDF から読むページ数の上限。 |
| `ATTACHMENT_MAX_BYTES` | `5242880` | 1 件あたりのバイト数の上限（base64 を復号した後・5MiB）。超えたら解析せず注記だけ付ける。web が 1 件 4.5MB まで許すので、その少し上に置いている。 |
| `ATTACHMENT_MAX_FILES` | `5` | 1 メッセージで読む**文書**の件数の上限。**画像は数えない**（画像は `ATTACHMENT_MAX_IMAGES` で数える）。web の 1 通あたりの文書の上限（5 件）と揃える。web は文書と画像を別枠で許すため、ここで画像も数えると、1 通に文書 5 件＋画像 3 件を付けたときに 3 件が読み飛ばされてしまう。 |
| `ATTACHMENT_MAX_IMAGES` | `3` | モデルへ渡す**画像**の枚数の上限。**1 リクエスト（送る会話の全体）で数え**、新しいメッセージの画像から順に割り当て、超えた古い画像は `status="skipped"` の注記にする。**画像は文字の予算（上の 2 つ）を食わない**（別枠）。web の 1 通あたりの画像の上限（3 件・1 件 2MB）と揃える。 |
| `ATTACHMENT_PARSE_TIMEOUT_MS` | `10000` | 1 件の解析に使ってよい時間。超えたら打ち切って注記にし、推論そのものは通す。 |
| `ATTACHMENT_CACHE_ENTRIES` | `32` | 取り出した結果をメモ化する件数の上限（base64 の SHA-256 を鍵にした LRU）。履歴は毎回まるごと送り直されるので、同じ添付の解析を繰り返さないために効かせる。件数の上限はメモリを使いすぎないための安全弁。 |

**読める形式**：`pdf`・`txt`・`md`・`csv`・`html`・`docx`・`xlsx`（文字を取り出して渡す）と、
**画像の PNG・JPEG**（そのまま渡す）。画像を渡せるのは、画像の入力を公表しているモデル
（`gemma4:e4b`・`gemma4:e2b`・`gemma4:26b`・`gemma4:31b`）を選んでいるときだけ。

**受け付けない形式**：

- `.webp` — 同梱 Ollama が使う画像ライブラリ（`golang.org/x/image`）の webp のデコーダに既知の
  脆弱性（クラッシュとメモリ枯渇の DoS）があり、上げ先が出ていないため渡さない
  （[GO-2026-5061](https://pkg.go.dev/vuln/GO-2026-5061)・CVE-2026-46603）。
- `.gif` — 同梱 Ollama が `invalid image input` で断るため渡さない。
- `.doc`・`.xls` — 現役の純 JS の実装が無く読めない。web の添付の選択肢にも出ない。

読めない形式・パスワード付き・壊れたファイルは、黙って捨てずに「読めなかった」旨の注記を残す。
推論そのものは通る。

**画像の検査**（env では変えられない。api の定数）：

- 形式は**中身の先頭のバイト**で判定する（PNG＝`89 50 4E 47 0D 0A 1A 0A`、JPEG＝`FF D8 FF`）。
  名乗り（`mediaType`）と中身が食い違うもの、どちらでもないもの、読み取れないものは**モデルへ渡さず**
  「読めなかった」旨の注記にする。拡張子や名乗りだけを信じない。
- 寸法の上限は**各辺 10000px・2500万画素**。超えるものも渡さず注記にする（展開すると数百 MB に
  なるため）。

**docx・xlsx（zip）の検査**（同じく api の定数）：解析の前に、zip の中身を**実際に展開して数える**。
**zip が申告した大きさは信じない**（zip 爆弾は申告をいくらでも小さく偽れるため）。次のものは解析せず、
「読めなかった」旨の注記にする。

- 展開した**合計が 100MB** を超える、または**エントリが 1 万**を超える（`too_large`）
- **暗号化**されている、または deflate と無圧縮以外の方式で固めてある（`unreadable`）
- エントリとエントリの**間に隠れた領域**がある（`unreadable`）

**上限の目安**。以下は **`gemma4:e2b`・CPU のみ・1 台（RAM 11GB 級）での実測**にもとづく目安で、
測り方を変えれば数字も変わる。**1 字あたりのトークン数はモデル（トークナイザ）ごとに違う**ので、
別のモデルを使うときは自分の環境で測り直すこと。

- 日本語は **1 字 ≒ 0.5〜0.6 トークン**。既定の 5000 字はおよそ **2800 トークン**で、
  `OLLAMA_CONTEXT_LENGTH=8192` の中に system プロンプト・質問・出力のための余白が十分に残る。
  （`4096` では、この 2800 トークンが文脈の大半を占めてしまう。）
- 一方、CPU の機械では、資料を含む 1 回の応答に**数分**かかることがある（実測で最大 約 6 分）。
  **上限を上げるほど遅くなる。**
- 速い機械（GPU や潤沢な RAM）なら `.env` で上げてよい。上げるときは `OLLAMA_CONTEXT_LENGTH` にも
  同じだけ余白が要る。
- **画像は文字とは別に入力トークンを使う。** `gemma4:e2b` の実測では 1 枚あたり
  **約 270 トークンが上限**（896×896 で約 263・1024×768 で約 273・3000×2000 で約 267）。
  ごく小さい画像は少なく、1×1 で約 56。**大きい画像を送っても頭打ちになる**ので、既定の 3 枚でも
  約 800 トークンどまりで、資料 5000 字（約 2800）と合わせて `8192` に収まる。

## 5. RAG（検索拡張生成）

> RAG は `--profile embedding` が必要（tei サービス起動）。すべて既定で動作する微調整ノブ。

| 変数 | 既定 | 説明 |
|---|---|---|
| `RAG_TOP_M` | `10` | 最終返却チャンク数。 |
| `RAG_FETCH_K` | `20` | ベクトル/全文の各取得数。 |
| `RAG_RRF_K` | `60` | 順位融合(RRF)定数。 |
| `RAG_MAX_CHUNK_SIZE` | `1000` | 1 チャンク最大文字数。 |
| `RAG_CHUNK_OVERLAP` | `120` | 隣接チャンクのオーバーラップ。 |
| `RAG_BIGM_SIMILARITY_LIMIT` | `0.2` | pg_bigm 全文しきい値（下げ＝再現↑/精度↓）。 |
| `EMBEDDING_BACKEND` | `tei` | 埋め込み経路（`tei` ローカル / `openai`）。 |
| `EMBEDDING_MODEL_PATH` | `/models/ruri-v3-310m-onnx-int8` | int8 量子化版（高速・精度 -10pt 許容）。fp32 は `/models/ruri-v3-310m-onnx`。 |
| `EMBEDDING_MAX_BATCH_TOKENS` / `_MAX_CLIENT_BATCH_SIZE` | `4096` / `8` | TEI warmup バッチ。低メモリ機の OOM 回避に絞る。 |
| `EMBEDDING_DEFAULT_TIMEOUT_MS` | `300000` | 埋め込みタイムアウト。 |

### ナレッジ集への投入（自分の文書を入れて検索と質問をする）

> 画面から入れた文書を、api が**同期**で 3 段に分けて作ります：**原本**をそのまま
> `KNOWLEDGE_BUCKET_NAME` のバケットへ、**抽出テキスト**と**チャンク・埋め込み**を PostgreSQL へ。
> 抽出に使う処理はチャットの添付と同じですが、**上限は添付（`ATTACHMENT_*`）とは別**に持ちます。
> **添付と違い、上限を超えたときは切り詰めずに投入そのものを断ります**。ナレッジ集で文書の後半が
> 黙って欠けると、検索で見つからないまま「該当なし」になり、原因が利用者から見えないためです。
> 投入にかかる時間を実質決めるのは `KNOWLEDGE_MAX_CHUNKS` です（1 チャンクごとに埋め込みを作るため）。

| 変数 | 既定 | 説明 |
|---|---|---|
| `KNOWLEDGE_MAX_CHUNKS` | `300` | 1 文書あたりのチャンク数の上限。超えたら投入を断る。 |
| `KNOWLEDGE_MAX_BYTES` | `20971520` | 原本 1 件のバイト数の上限（20MiB）。添付（5MiB）より大きい文書を見込んだ値。 |
| `KNOWLEDGE_MAX_CHARS` | `300000` | 抽出したテキストの文字数の上限。`KNOWLEDGE_MAX_CHUNKS` × `RAG_MAX_CHUNK_SIZE`（300×1,000）の目安。 |
| `KNOWLEDGE_MAX_PAGES` | `300` | pdf から読むページ数の上限。添付（20 ページ）より大きい文書を見込んだ値。 |
| `KNOWLEDGE_PARSE_TIMEOUT_MS` | `120000` | 1 件の抽出に使ってよい時間（2 分）。添付（10 秒）の 12 倍。 |

> `KNOWLEDGE_BUCKET_NAME`（原本の置き場所）は [§11](#11-オブジェクトストレージseaweedfs--s3) にあります。
>
> **既定値はすべて仮置き**です。読める形式は添付と同じ（`pdf`・`txt`・`md`・`csv`・`html`・`docx`・`xlsx`）で、
> 画像は受け付けません（文字が取れないため）。

### リランカ（精度向上・`--profile rerank` 必要）

| 変数 | 既定 | 説明 |
|---|---|---|
| `RERANK_ENABLED` | `false` | cross-encoder で Hit@1 向上（法令 bench 45%→90%）。`true` ＋ tei-reranker 起動で有効。 |
| `RERANK_CANDIDATES` | `20` | rerank 候補プール（最終は `RAG_TOP_M` に絞る）。 |
| `RERANK_DEFAULT_TIMEOUT_MS` | `60000` | rerank タイムアウト。 |
| `RERANKER_MODEL_PATH` | `/models/ruri-v3-reranker-310m-onnx-int8` | int8 版。fp32 は `/models/ruri-v3-reranker-310m-onnx`。 |
| `RERANKER_MAX_BATCH_TOKENS` / `_MAX_CLIENT_BATCH_SIZE` | `4096` / `512` | TEI バッチ。 |
| `RERANK_BACKEND` / `RERANK_BASE_URL` | 内部既定 | 通常変更不要。 |

## 6. 画像生成（stable-diffusion.cpp・`--profile image`）

| 変数 | 既定 | 説明 |
|---|---|---|
| `IMAGE_BACKEND` | `sdcpp` | 経路選択（現状 sdcpp のみ）。 |
| `SDCPP_MODEL_FILE` | `v1-5-pruned-emaonly.safetensors` | `./sdcpp/models/` に置いたモデルファイル名。 |
| `IMAGE_GENERATION_TIMEOUT_MS` / `IMAGE_POLL_INTERVAL_MS` | `300000` / `1000` | CPU 推論用に長め。 |
| `IMAGE_GENERATION_MODEL_IDS` / `IMAGE_DEFAULT_MODEL` | `[]` / 空 | 許可リスト / 既定モデル。 |

## 7. 文字起こし（faster-whisper・`--profile transcribe`）

| 変数 | 既定 | 説明 |
|---|---|---|
| `WHISPER_MODEL` | `deepdml/faster-whisper-large-v3-turbo-ct2` | HF リポ名。**事前 pull 必須**（自動 DL されない）。 |
| `WHISPER_BASE_URL` | `http://whisper:8000/v1` | speaches のベース URL。 |
| `WHISPER_LANGUAGE` | 空（自動検出） | 言語ヒント。 |
| `WHISPER_TIMEOUT_MS` | `600000` | 長尺見込みのタイムアウト。 |

## 8. 機能トグル（profile）

| 変数 | 既定 | 説明 |
|---|---|---|
| `COMPOSE_PROFILES` | `llm` | 起動する機能群。`llm,embedding,rerank,image,transcribe,queue,sandbox` から選ぶ。web メニューも自動連動。 |
| `ENABLED_USE_CASES` | 空 | profile 自動連動を上書きする上級者向け JSON（指定時優先）。 |

## 9. Code Interpreter（任意コード実行・`--profile sandbox`）

> 任意 Python 実行。`SANDBOX_ACCEPT_RISK=1` を明示しないと起動中止。詳細・脅威モデルは
> [sandbox-acceptance-decision.md](./sandbox-acceptance-decision.md) / [sandbox-threat-model.md](./sandbox-threat-model.md)。

| 変数 | 既定 | 説明 |
|---|---|---|
| `SANDBOX_ACCEPT_RISK` | 空 | `1` でリスク受容（必須・二段確認）。 |
| `SANDBOX_BASE_URL` | `http://sandbox:8080` | api → sandbox 委譲先。 |
| `SANDBOX_MAX_FILE_BYTES` / `SANDBOX_MAX_OUTPUT_BYTES` | `8388608` / `262144` | sandbox 側の入出力上限。 |
| `SANDBOX_MAX_CONCURRENCY` / `SANDBOX_WALL_MS` | `4` / `60000` | 同時実行 / 壁時計上限。 |
| `CODE_INTERPRETER_MODEL` | 空 | コード生成 LLM（モデル階層連動・空なら `LLM_DEFAULT_MODEL`）。 |
| `CODE_INTERPRETER_TIMEOUT_MS` | `60000` | api 側 実行タイムアウト。 |
| `CODE_INTERPRETER_MAX_ATTEMPTS` | `3` | 生成リトライ回数。 |
| `CODE_INTERPRETER_MAX_FILE_BYTES` | `26214400` | 入力ファイル合計上限（api 側）。 |

## 10. ExApp（追加 AI アプリ・`--profile queue`）

| 変数 | 既定 | 説明 |
|---|---|---|
| `SQS_ENDPOINT` / `EXAPP_QUEUE_URL` | ElasticMQ 既定 | 非同期キュー。 |
| `EXAPP_ALLOW_PRIVATE_ENDPOINTS` / `EXAPP_ENDPOINT_ALLOWLIST` | `false` / 空 | SSRF ガード（private の宛先）。ローカル ExApp を叩くには `true`＋allowlist（host または IPv4 CIDR、カンマ区切り）。**api と worker の両方が読むので同じ値にする**（下の「宛先の検査」）。 |
| `EXAPP_INVOKABLE_HOSTNAMES` | 空 | 公開の宛先として呼び出してよいホスト名（JSON の配列）。**空なら公開の宛先はすべて拒否**。api と worker の両方が読む。書き方は下の「公開の宛先の許可リスト」。 |
| `EXAPP_HTTP_TIMEOUT_MS` | `30000` | 外部呼び出し 1 回の期限。ヘッダーの受信から本文を読み終えるまでの全体に掛かる。過ぎたら中断して再試行する。worker は 1 件のジョブに、この値＋30 秒の期限も掛ける。 |
| `EXAPP_MAX_RESPONSE_BYTES` | `33554432`（32MiB） | 外部呼び出しの応答本文の上限（バイト）。超えたら読み込みを中断し、そのジョブを error で終える（再試行しない）。artifacts は base64 で本文に入るため、元のファイルの約 1.33 倍になる。大きな成果物を返す ExApp を使うときは上げる。 |
| `EXAPP_ARTIFACT_THRESHOLD_BYTES` | `10240` | これ超の出力は artifacts バケットへ退避。 |
| `EXAPP_APIKEY_ENC_KEY` | 空 | apiKey 暗号鍵（任意）。設定時は worker と同一値必須 → 機密扱い [§12](#12-機密値と-secrets)。 |

### 宛先の検査

AI アプリの宛先（endpoint）は、**api が登録・更新・複製の時に**、**worker が呼び出しの直前に**、同じ規則で
検査します。片方にだけ値を渡すと、登録で止まる（400）か、登録できても実行が error になります。

1. URL として読めない・`http:` と `https:` 以外・利用者名やパスワードを含む・`#` を含む → 拒否
2. localhost・プライベートの IPv4・リンクローカル・**点を含まないホスト名（コンテナ名など）**・IPv6 のアドレス
   → private の宛先。`EXAPP_ALLOW_PRIVATE_ENDPOINTS=true` かつ `EXAPP_ENDPOINT_ALLOWLIST` に一致する時だけ
   許可（`http:` も可）
3. それ以外 → 公開の宛先。`https:` に限り、`EXAPP_INVOKABLE_HOSTNAMES` に一致する時だけ許可

拒否の理由コードは、`EXAPP_ENDPOINT_PRIVATE_BLOCKED`（private を許していない）・
`EXAPP_ENDPOINT_PRIVATE_NOT_ALLOWED`（allowlist に無い）・`EXAPP_ENDPOINT_HTTPS_REQUIRED`（公開の宛先が http）・
`EXAPP_ENDPOINT_NOT_INVOKABLE`（公開の宛先が許可リストに無い）・`EXAPP_ENDPOINT_INVALID` です。
ログとエラーには理由コードとホスト名だけが出ます（URL の全体は出しません）。

**IPv6 の宛先**は、アドレスに点を含まないため、すべて private の宛先として扱われます。
`EXAPP_ENDPOINT_ALLOWLIST` にはアドレスを角括弧付き（`[fd00::1]`）でも無し（`fd00::1`）でも書けます
（どちらも同じに一致します）。CIDR で書けるのは IPv4 だけです。`EXAPP_INVOKABLE_HOSTNAMES` に IPv6 を
書いても、先に private として判定されるので効きません。

**限界**：ホスト名の DNS は引きません。公開のドメインでも、名前の解決先が内部のアドレスなら届いてしまいます。
公開の宛先は、信頼できるホストに絞って許可してください。

### 公開の宛先の許可リスト（`EXAPP_INVOKABLE_HOSTNAMES`）

JSON の配列で、項目は次の 4 種です。`.env` には引用符で囲まずに 1 行で書きます。

| 項目 | 一致するもの |
|---|---|
| `"api.example.com"` | ホスト名の完全一致 |
| `"*.example.com"` | `a.example.com` などのサブドメイン（**親の `example.com` そのものは含まない**） |
| `{"regex": "app-[0-9]+\\.example\\.com"}` | ホスト名の全体に一致する正規表現（大文字と小文字は区別しない） |
| `"*"` | すべてのホスト名 |

```dotenv
EXAPP_INVOKABLE_HOSTNAMES=["api.example.com","*.apps.example.com"]
```

- 書くのはホスト名だけです。スキーム・パス・ポートは書けません（ポートでは絞れず、どのポートにも一致します）。
  国際化ドメインは punycode（`xn--...`）で書きます。
- 読めない項目は 1 つずつ捨て、残りを使います。値全体が JSON として読めない・配列でないときは、空と同じ
  （公開の宛先をすべて拒否）になります。
- **誰でもサブドメインを作れる共有のドメイン**（クラウドの関数や API ゲートウェイの既定のドメインなど）を
  `*.` や regex でまとめて許可しないでください。第三者が用意した宛先まで呼び出せてしまいます。
  その場合は使うホスト名を完全一致で並べます。
- regex では量指定子を入れ子にしないでください（例 `(.*\.)*example\.com`）。長いホスト名で照合の時間が急に
  伸びます。

## 11. オブジェクトストレージ（SeaweedFS / S3）

| 変数 | 既定 | 説明 |
|---|---|---|
| `S3_PUBLIC_ENDPOINT` | `https://localhost:8443` | presigned URL のブラウザ到達用。LAN 公開時は実 IP/FQDN に。**nginx はこの値から画面の `Content-Security-Policy` を組み立てる**（署名付き URL への出し入れと、添付画像・動画の表示を許す宛先）。起動時に 1 度だけ展開するため、変えたら nginx を作り直すこと（`reload` では変わらない）。→ [operations.md](operations.md#画面に付けるヘッダcontent-security-policy) |
| `FILE_PUBLIC_HOST` | `localhost` | 添付（chat の `extraData` の s3 参照）の URL 検証用ホスト名。api は保存要求の URL の **hostname だけ**をこの値と比べる（`https` 必須）ため、スキームもポートも含めず小文字で書く。**`S3_PUBLIC_ENDPOINT` を変えたら、その hostname を必ずここにも設定する**（例：`https://192.168.1.10:8443` → `192.168.1.10`）。不一致だと添付付きメッセージの保存が 400 になる。 |
| `S3_INTERNAL_ENDPOINT` | `http://seaweedfs:8333` | 内部直結（通常変更不要）。 |
| `S3_REGION` / `S3_ACCESS_KEY_ID` | `us-east-1` / `genai-s3-dev-key` | 署名 region / アクセスキー。 |
| `FILE_BUCKET_NAME` / `AUDIO_BUCKET_NAME` / `ARTIFACTS_BUCKET_NAME` | `genai-*` | バケット名。 |
| `KNOWLEDGE_BUCKET_NAME` | `genai-knowledge` | ナレッジ集に入れた文書の**原本**の置き場所。チャットの添付（`FILE_BUCKET_NAME`）とは寿命と削除の規則が違うため、バケットを分けている（添付は会話を消せば用済みだが、こちらは利用者が消すまで残り、抽出のやり直しの元になる）。投入の上限は [§5 の「ナレッジ集への投入」](#ナレッジ集への投入自分の文書を入れて検索と質問をする) を参照。 |
| `API_JSON_BODY_LIMIT` | `48mb` | api リクエストボディ上限。添付は base64 で本文に載る。**web は文書と画像を別枠で数える**ため、1 通に文書 5 件×4.5MB（base64 で約 30MB）と画像 3 件×2MB（約 8MB）＝**合計 約 38MB** を載せられる。**会話の履歴は毎回まるごと送り直される**ので、添付を含む会話が長く続くとこの上限を超えうる（超えると 413）。そのときは値を上げるか、会話を分ける。**上げるときは nginx の `/api/` の上限（`nginx/conf.d/api-proxy.inc` の `client_max_body_size 48m`）も同じだけ上げる**（nginx 側が低いと api に届く前に 413 になる）。→ [operations.md](operations.md#api-の要求の上限レート制限と本文の大きさ) |

> `S3_SECRET_ACCESS_KEY` は機密 → [§12](#12-機密値と-secrets)。

## 12. 機密値と secrets

以下は `.env` 直書きも可能ですが、**本番は docker secrets 推奨**（`docker-compose.secrets.yml` オーバーレイ）：

| 機密変数 | dev 既定 | 本番 |
|---|---|---|
| `POSTGRES_PASSWORD` / `KEYCLOAK_DB_PASSWORD` / `KEYCLOAK_ADMIN_PASSWORD` | `changeme` | **必ず変更**。secrets ファイル化。 |
| `KEYCLOAK_ADMIN_CLIENT_SECRET` | `genai-admin-dev-secret-change-me` | `.env` 方式では `gen-secrets.sh` 実行時にレンダリング実体（realm import）の生成値へ**自動整合**（未設定・空・dev 既定値のとき）。独自値にする場合は Keycloak 側 client secret も一致させる。 |
| `S3_SECRET_ACCESS_KEY` | `genai-s3-dev-secret-change-me` | `.env` 方式では `gen-secrets.sh` 実行時に生成値へ**自動整合**（`secrets/s3.config.json` と一致）。独自値にする場合は同ファイルと一致させる。 |
| `EXAPP_APIKEY_ENC_KEY` | 空（平文保存） | 暗号化する場合に設定（api/worker 同一値）。 |
| クラウド LLM の `*_API_KEY` | 空 | 利用時に設定（`.env.example` には書かない）。 |

secrets 化の手順：

```bash
./scripts/gen-secrets.sh        # secrets/* を生成（手動・.gitignore）
docker compose -f docker-compose.yml -f docker-compose.secrets.yml up -d
```

詳細は [docs/operations.md（パスワードの扱い）](operations.md#パスワードの扱いenv-と-docker-secrets) を参照。

## 13. メモリの上限（api・worker・sdcpp）

1 つのサービスがメモリを使い切ったときに、ホスト上のほかのコンテナまで巻き込まないための上限です
（`mem_limit`）。上限に達したサービスだけが止まり、`restart: unless-stopped` で戻ります。
ホストのメモリより大きい値にしても害はありません（そのときは上限として効かないだけです）。

| 変数 | 既定 | 説明 |
|---|---|---|
| `API_MEM_LIMIT` | `4608m` | api コンテナの上限。文書の解析の子プロセスもこの中で数える。 |
| `API_MAX_OLD_SPACE_MB` | `1024` | api 本体の V8 ヒープの上限（MiB、`NODE_OPTIONS=--max-old-space-size`）。子プロセスには引き継がれない。 |
| `WORKER_MEM_LIMIT` | `1536m` | worker コンテナの上限（`--profile queue`）。 |
| `WORKER_MAX_OLD_SPACE_MB` | `512` | worker の V8 ヒープの上限（MiB）。 |
| `SDCPP_MEM_LIMIT` | `8g` | 画像生成（sdcpp）コンテナの上限（`--profile image`）。 |

値の書き方は Docker の `mem_limit` と同じです（`4608m`・`8g` など）。ヒープの上限は MiB の整数で書きます。

### 既定値の決め方

**api（4608m ＝ 本体 1536 ＋ 子プロセス 2 × 1536）**

- api は、チャットの添付とナレッジ集に入れる文書（PDF・HTML・docx・xlsx）を、別の子プロセスで解析します。
  子プロセスは 1 つの api で同時に 2 件までで、ヒープの上限は添付で 256MiB、ナレッジ集で 1024MiB です。
  ヒープの外（展開したバイト列など）も含めた RSS が「ヒープの上限＋512MiB」を超えると、api が子プロセスを止めます。
  したがって子プロセス 1 件は最大で約 1536MiB、2 件で約 3072MiB です。
- 本体はヒープ 1024MiB に、ヒープの外の 512MiB（リクエストの本文 `API_JSON_BODY_LIMIT` 既定 48MB の Buffer、
  base64 から戻した添付、コード）を足して 1536MiB と見込んでいます。
- 本体のヒープは `mem_limit` より先に止まるようにしてあります。上限に達すると、OOM kill ではなく
  `JavaScript heap out of memory` のログを残して落ちるので、原因を追えます。
- **値を変えるときは `API_MEM_LIMIT − API_MAX_OLD_SPACE_MB ≥ 3584MiB` を保ってください**
  （ヒープの外 512 ＋ 子プロセス 3072）。これを割ると、ナレッジ集の取り込みが 2 件重なったときに
  コンテナの中で OOM kill が起き、api 本体が止められることがあります。

**worker（1536m ＝ ヒープ 512 ＋ ヒープの外 1024）**

- worker は ExApp の実行と文字起こしのキューを、それぞれ 1 件ずつ処理します。
- 文字起こしは音声（既定の上限 128MiB）をストレージから読み込み、whisper へ送ります。送るまでに音声の複製が
  数個できるため、ヒープの外に数百 MiB を見込みます。ExApp の応答（`EXAPP_MAX_RESPONSE_BYTES` 既定 32MiB）も
  同時に載りえます。この 2 つとコードの分で、ヒープの外を 1024MiB としています。

**sdcpp（8g）**

- 既定のイメージは CPU 専用のビルドで、起動の引数には重みや VAE を GPU へ置く指定がありません。
  重みと計算用の領域は、すべてホストのメモリに載ります（GPU のメモリは使いません）。
- 必要な量は「モデルの重み」＋「生成する画像の大きさに応じた計算用の領域」です。計算用の領域は画像の
  画素数より速く増えます。既定モデル（SD1.5 `v1-5-pruned-emaonly.safetensors`）の本来の大きさである
  512×512 が収まる値として 8g にしています（下の実測で 4628MiB）。
- **1024×1024 は 8g では足りません**（実測で 11334MiB）。この大きさや、大きいモデル（SDXL など）を使うときは、
  `SDCPP_MEM_LIMIT=14g` などに上げてください。画像生成が失敗し、そのときに sdcpp が再起動している
  （`docker compose ps` の起動からの時間が戻っている）ときは、この上限に当たっている見込みが高いです。

### 実測（2026-12-06）

上限を付けずに動かし、各場面の最大の使用量を測った値です。CPU 24 コア・メモリ 62GB の機械（WSL2）で、
cgroup の `memory.stat` の `anon`（プロセスが確保したメモリ）を 0.2 秒ごとに読みました。

| 場面 | コンテナ | 最大（anon） | 既定の上限に対する割合 |
|---|---|---|---|
| 何もしていない | api / worker / sdcpp | 44MiB / 35MiB / 2956MiB | — |
| チャットの添付（HTML 約 4.5MB × 5 件の要求を 2 本同時に） | api | 1002MiB | 22% |
| ナレッジ集への投入（HTML 約 19MB を 2 件同時に。どちらも解析の子プロセスがメモリの上限で打ち切られた） | api | 2409MiB | 52% |
| 文字起こし（WAV 約 118MB・約 1 時間） | worker | 624MiB | 41% |
| 画像生成（SD1.5・512×512・20 ステップ） | sdcpp | 4628MiB | 56% |
| 画像生成（SD1.5・1024×1024・10 ステップ） | sdcpp | 11334MiB | 138%（収まらない） |

- ナレッジ集の行は、解析の子プロセス 2 件が同時に上限まで膨らんだ、最も重い場合に当たります。
- 文字起こしでは、whisper（上限なし）も anon で最大 4524MiB を使いました。
- 速さの違う機械でも、最大の量はほぼ入力の大きさで決まります。ただし、空きの少ない機械ではスワップに出た分が
  数えられないため、少なめに出ます。

### 自分の環境で測る

普段の操作（大きめの添付、ナレッジ集への投入、文字起こし、画像生成）をしながら、各コンテナの `anon` を見て、
それに余裕を足してください。

```bash
docker compose exec api sh -c 'grep "^anon " /sys/fs/cgroup/memory.stat'
```

`memory.current` と `memory.peak` には、モデルファイルを読んだときのページキャッシュも入ります（sdcpp では
約 4GB）。ページキャッシュは上限に近づくと先に捨てられるので、上限を決めるときは `anon` を見ます。

`mem_limit` だけを付けると、Docker はホストのスワップを同じ量まで使わせます。上限に近づくと止まる前に
遅くなるのはこのためです。

---

## 14. 時間帯（`GENAI_TZ`）

全部のコンテナの時間帯を 1 つの変数で決めます。既定は日本時間です。

| 変数 | 渡す先 | 既定 | 説明 |
|---|---|---|---|
| `GENAI_TZ` | 全サービス（環境変数 `TZ` として） | `Asia/Tokyo` | コンテナの時間帯（IANA 名。例 `UTC`・`Asia/Tokyo`）。プロセスの時刻とログの時刻がこれで出ます。UTC に戻すなら `GENAI_TZ=UTC`。 |

- **変数の名前を `TZ` にしていないのは、** compose の変数の埋め込みではシェルの環境変数が `.env` より優先されるためです。
  名前が `TZ` だと、操作する人のシェルや CI の `TZ` が `.env` より勝って、黙って入ります。
  `GENAI_TZ` もシェルに書けば `.env` より優先されるので、`.env` に書いた値が効かないときはシェルを確かめてください。
- **IANA 名で書いてください。** `JST-9` のような POSIX の書き方は、Go（ollama・seaweedfs・mailpit・dozzle）と
  Java（keycloak・elasticmq）が読めず、UTC として動きます。
- **業務 DB（`postgres`）と `keycloak-db` のサーバの `timezone` は UTC に固定です（`GENAI_TZ` に従いません）。**
  環境変数 `TZ`・`PGTZ` も UTC に固定しています。業務 DB の時間帯を変えると、api が書く日時の列がずれるためです
  （2026-12-11 の確かめ）。サーバのログの時刻（`log_timezone`）だけが `GENAI_TZ` に従います。
- 次の値も、書かなければ `GENAI_TZ` に従います。
  - `LLM_BUDGET_TZ`（[§4](#使用量の記録と-cloud-の予算上限)）：予算の日と月の区切り。
  - pg_cron の `cron.timezone`：ジョブの時刻の読み方。compose の postgres が渡します。
- **api のログの `time` は、`TZ` の時差付き（例 `+09:00`）で出ます。** nginx のアクセスログの `time` も同じです。
- **時間帯のデータ（`/usr/share/zoneinfo`）がイメージに無いサービス**には、一度きりのサービス `tzdata-init` が
  nginx のイメージから写したデータ（ボリューム `tzdata`）を、読み取り専用でつなぎます。
  対象は api・worker・migrate・echo-exapp・ollama・seaweedfs・seaweedfs-init・sdcpp・whisper・tei・tei-reranker です。
  ホストの `/usr/share/zoneinfo` をつながないのは、Windows（Docker Desktop）や macOS でも同じに動かすためです。
- **時間帯に従わないもの**
  - tei・tei-reranker のログの時刻：`TZ` を渡しても UTC のまま出る見込みです（ログの部品が既定で UTC を使うため）。
  - `docker logs -t`・`docker compose logs -t` の行頭の時刻：Docker が付ける UTC です。
  - Dozzle の画面の時刻：見る人のブラウザの時間帯で出る見込みです。
  - Code Interpreter（sandbox）の中で動くコード：NsJail の中には `TZ` を渡さないので UTC です。
  - 画面（web）の時刻：見る人のブラウザの時間帯で出ます。
- 変えた後の反映は `docker compose up -d` です。`TZ` が変わったコンテナは作り直されます
  （[operations.md「時間帯（日本時間と UTC）」](operations.md#時間帯日本時間と-utc)）。
