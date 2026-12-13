# Connected Family — integration checkpoint
Public project configuration is deliberately stored in cloud-config.js. No secret/service-role keys, real passwords or family identities are stored. Development parent.html uses authenticated password login, RPC membership and aggregate summary. Access tokens are in memory. The development app now has a test-only learner login and account-scoped queue for completed quiz missions; guest history is not uploaded. No real learner accounts accepted by this client. No production deploy.

SQL migration and transactional smoke test were reported successful by the project owner. Public signups and anonymous sign-ins reported disabled; disposable accounts reported created and provisioned. Project owner reported PASS: Live API integration; 17 checks passed. This is user-reported evidence, not an independent rerun. Test only with disposable identities until approval. The existing main branch is not changed. The actual parent dashboard is accessed via local HTTP preview (see README) at /v2/parent.html. The summary is a rolling 7-day window, not a calendar-week email report.

Owner reported PASS: atomic session sync; retry and access checked; synthetic data rolled back. This is owner-reported, not independently rerun.

Mock checks of client owner binding, payload retry, local isolation, timing clamp and syntax passed. The full browser flow remains untested. Active time is estimated while visible with activity within the last 60 seconds.

Remaining: browser test of learner quiz -> atomic RPC -> parent dashboard; remote history retrieval and review/pin/plan sync; dashboard-friendly topic names; weekly report delivery; real-family provisioning and deletion/retention. No email job or real-family upload is enabled.
