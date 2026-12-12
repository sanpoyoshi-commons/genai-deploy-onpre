# /api/ の 2 つの location（default.conf）が読む共通の設定。
# 拡張子を .conf にしないのは、conf.d/*.conf として http の直下で読まれないようにするため。

# 本文の上限は api の API_JSON_BODY_LIMIT の既定（48mb）にそろえる。api の本文は JSON だけで、
# 添付は base64 で本文に載る。ファイル本体は署名付き URL で 8443 番（S3）へ直接送るので、
# ここは通らない。API_JSON_BODY_LIMIT を上げるときは、この値も同じだけ上げる。
client_max_body_size 48m;

# 要求率と同時接続数の上限（zone と値の根拠は 01-ratelimit.conf）。
# limit_req / limit_conn を複数並べると、すべてが効く。
limit_req  zone=api_req_user burst=60  nodelay;
limit_req  zone=api_req_ip   burst=300 nodelay;
limit_conn api_conn_user 8;
limit_conn api_conn_ip   64;
limit_req_status  429;
limit_conn_status 429;

proxy_pass https://api_upstream;

# 内部 TLS：api の自己署名証明書を内部 CA で検証
proxy_ssl_trusted_certificate /etc/nginx/certs/ca.crt;
proxy_ssl_verify       on;
proxy_ssl_verify_depth 2;
proxy_ssl_name         api;
proxy_ssl_server_name  on;

proxy_http_version 1.1;
proxy_set_header Host              $host;
proxy_set_header X-Real-IP         $remote_addr;
proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
proxy_set_header X-Forwarded-Proto $scheme;
proxy_set_header X-Forwarded-Host  $host;
# request_id を hop 横断トレース用に api へ伝搬
# （クライアント送信があれば優先、無ければ 00-logging.conf の map で nginx が生成）。
proxy_set_header X-Request-Id      $req_id;

# LLM ストリーミング（/api/predict/stream の JSONL/SSE）対応。
# ローカル CPU 推論はモデルのコールドロード（7B で ~50 秒）＋逐次生成で
# 既定 proxy_read_timeout 60 秒を容易に超え 504 になるため大幅に延長する。
# 大きいプロンプト（ダイアグラム生成 ~7-8K トークン）は CPU プレフィルだけで
# 10 分超かかり、その間は 1 トークンも流れない（無通信）。プレフィル完了前に
# 接続が切れないよう、api 側 LLM_DEFAULT_TIMEOUT_MS（30分）と整合させる。
# またバッファを無効化してチャンクを即時クライアントへ flush する（逐次描画）。
proxy_buffering    off;
proxy_cache        off;
proxy_read_timeout 1800s;
proxy_send_timeout 1800s;
