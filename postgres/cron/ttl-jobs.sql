-- ============================================================================
-- genai-deploy-onpre: 期限を過ぎた行を消す pg_cron のジョブ
--   compose の postgres-cron-init が、migrate の後に psql で流す（`docker compose up -d` のたびに走る）。
--
-- 冪等：
--   * 拡張は CREATE EXTENSION IF NOT EXISTS。
--   * ジョブは名前付きの cron.schedule。同じ名前・同じ利用者で呼ぶと、既存のジョブを上書きする
--     （cron.job の (jobname, username) の一意制約による）。何度流しても重複しない。
--
-- 消す表と消し方：
--   * llm_usage : expire_at を過ぎた行。5 分ごとに最大 10,000 件。
--   * chats     : expire_at を過ぎたチャット。5 分ごとに最大 100 件。messages は外部キーの
--                 ON DELETE CASCADE でチャットと一緒に消える（messages 自身の expire_at では消さない）。
--   * system_contexts と、expire_at が NULL の行（ExApp の実行履歴・文字起こしのジョブ・
--     ナレッジ集など）は消さない。
--   1 回に消す件数に上限を付け、溜まっていても DB を長く押さえないようにする。
--
-- pg_cron の実行記録（cron.job_run_details）は自動では消えないため、毎日 1 回、7 日より古い
-- 行を消す。ジョブの時刻（分）は重ならないようにずらしている（時刻は日本時間。compose の
-- postgres が cron.timezone=Asia/Tokyo を渡す）。
--
-- ジョブを止めたい時：SELECT cron.unschedule('<ジョブ名>');
--   （ただし、このファイルが次に流れた時に作り直される。恒久的に止めるにはこのファイルから消す）
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pg_cron;

-- llm_usage：毎時 1,6,11,…,56 分。
SELECT cron.schedule(
  'ttl-llm-usage',
  '1-59/5 * * * *',
  $$DELETE FROM llm_usage WHERE id IN (SELECT id FROM llm_usage WHERE expire_at < now() ORDER BY expire_at LIMIT 10000)$$
);

-- chats（messages は連鎖で消える）：毎時 3,8,13,…,58 分。
SELECT cron.schedule(
  'ttl-chats',
  '3-59/5 * * * *',
  $$DELETE FROM chats WHERE chat_id IN (SELECT chat_id FROM chats WHERE expire_at < now() ORDER BY expire_at LIMIT 100)$$
);

-- pg_cron の実行記録：毎日 03:17（日本時間）に、7 日より古い行を消す。
SELECT cron.schedule(
  'cron-job-run-details-purge',
  '17 3 * * *',
  $$DELETE FROM cron.job_run_details WHERE end_time < now() - interval '7 days'$$
);
