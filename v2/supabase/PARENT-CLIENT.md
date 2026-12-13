# Parent Dashboard development adapter

The module uses the documented Supabase password token endpoint and authenticated RPCs. It accepts a project URL and an sb_publishable_ key at runtime. No secret keys, real accounts, project configuration or authentication tokens are checked into Git. Access tokens are held in memory and discarded on logout or expiry; no refresh or persistent session is implemented yet.

Do not use real accounts until RLS smoke tests and actual API authorization tests pass. The adapter is read-only; it does not upload learning history or send mail. The mock tests are not proof of deployed security. The Supabase project has not been inspected from this environment.

Next: validate the SQL migration, disable public signups, test disposable accounts over the actual REST API, implement learner event sync and the dashboard UI. Verify recipient identities and delivery service before enabling any reports.
