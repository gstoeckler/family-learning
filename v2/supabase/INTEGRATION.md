# Connected Family — integration checkpoint
Public project configuration is deliberately stored in cloud-config.js. No secret/service-role keys, real passwords or family identities are stored. Development parent.html uses authenticated password login, RPC membership and aggregate summary. Access tokens are in memory. The app does not upload learner history yet. No production deploy.

SQL migration and transactional smoke test were reported successful by the project owner. Public signups and anonymous sign-ins reported disabled; disposable accounts reported created and provisioned. Live REST tests still required. Test only with disposable identities until approval. The existing main branch is not changed. The actual parent dashboard is accessed via local HTTP preview (see README) at /v2/parent.html. The summary is a rolling 7-day window, not a calendar-week email report.

Remaining: actual API access tests; atomic, idempotent learner-event upload and private account scoping; active-time tracking; dashboard-friendly topic names; weekly report delivery; real-family provisioning and deletion/retention. No email job or learner upload is enabled.
