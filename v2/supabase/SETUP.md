# Supabase setup — development only

1. Confirm this is a fresh project in the intended EU region. In SQL Editor, run the migration once. It creates empty tables and default-deny policies; no users or personal data.
2. Disable public self-registration and anonymous sign-ins in Authentication settings. Keep email confirmation enabled. Set allowed redirect URLs to the actual approved app URL when the client exists.
3. Before inviting real family users, test with separate disposable learner A, learner B, guardian A, guardian B and an unassigned authenticated account. Provision memberships as SQL administrator using synthetic user UUIDs; do not commit UUIDs or email addresses. Test anonymously, each learner, and each guardian. A learner may read and write only their own data. A guardian must get zero raw rows and may call ml_parent_summary only for their assigned learner. Unrelated or unassigned accounts must not see or write any records, including via forged learner_id or a cross-learner session ID. Check revocation, attempts replay, and report deduplication.
4. Production approval gate: live RLS tests pass, actual app integration tested on iPad, retention/deletion agreed, private content handling verified. Only then invite real users and link memberships as administrator. No self-service role changes.
5. The frontend may use project URL and publishable key only. Never put database password, secret/service-role key, SMTP secret or actual family data in source control. No mail scheduler or sender is enabled by this migration.
6. Verify dashboard figures against synthetic sessions and attempts; active_seconds is a client-reported estimate, not proof of attention. A due-review count includes modes and is not unique vocabulary count. The weekly aggregation endpoint currently summarizes sessions by end date; client integration and seven-day recall reporting are pending.

This is a draft foundation, not a deployed or independently security-tested backend.
