# Connected Family — integration checkpoint
Public project configuration is deliberately stored in cloud-config.js. No secret/service-role keys, real passwords or family identities are stored. Development parent.html uses authenticated password login, RPC membership and aggregate summary. Access tokens are in memory. The development app now has a test-only learner login and account-scoped queue for completed quiz missions; guest history is not uploaded. No real learner accounts accepted by this client. No production deploy.

SQL migration and transactional smoke test were reported successful by the project owner. Public signups and anonymous sign-ins reported disabled; disposable accounts reported created and provisioned. Project owner reported PASS: Live API integration; 17 checks passed. This is user-reported evidence, not an independent rerun. Test only with disposable identities until approval. The existing main branch is not changed. The actual parent dashboard is accessed via local HTTP preview (see README) at /v2/parent.html. The summary is a rolling 7-day window, not a calendar-week email report.

Owner reported PASS: atomic session sync; retry and access checked; synthetic data rolled back. This is owner-reported, not independently rerun.

Mock checks of client owner binding, payload retry, local isolation, timing clamp and syntax passed. The full browser flow remains untested. Active time is estimated while visible with activity within the last 60 seconds.

Remaining: browser test of learner quiz -> atomic RPC -> parent dashboard; remote history retrieval and review/pin/plan sync; dashboard-friendly topic names; weekly report delivery; real-family provisioning and deletion/retention. No email job or real-family upload is enabled.

Owner reported PASS: profile sync, retry, stale-write protection and privacy. Migration 003 and its SQL test passed according to the owner; browser/device acceptance remains outstanding.

Weekly report formatter, disabled-by-default server worker and migration 004 prepared; formatter checks passed, SQL and Edge Function not deployed or live tested. No emails sent, no real subscriptions or secrets configured. See WEEKLY-REPORT.md.

## Browser acceptance — 2026-12-14
Project owner reported: PASS: Moonlight Academy V2 Acceptance Test. All eight checklist steps successful (test learner login, quiz, vocabulary mission, memory pin, exam plan, profile sync, parent login and new missions visible). Owner-reported acceptance; not an independently observed browser run. Cross-device restoration/conflict testing and iPad acceptance remain open. Production family account provisioning, test account cleanup and weekly email activation remain gated; main must not be changed before release approval.
