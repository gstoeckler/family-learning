# Connected Family acceptance — release candidate
Development only, branch moonlight-v2. Do not enter real family account credentials.
Download v2/moonlight-connected-test.html using GitHub Download raw file and open it directly in Chrome on a Mac. No local server needed for the standalone test. For a second browser, open a separately downloaded copy. No external scripts. Auth tokens are held in memory; temporary learner progress is separated from guest progress. A file-origin browser may block requests or persistence; use the browser which passed the previous API test. The browser test is not a production release.

1. Open a learner session; sign in using the disposable learner account. Check profile sync status.
2. Complete a short quiz (score goal 1, answer one item, finish) and a 2-card vocabulary mission. Mark a memory hook. Create a test exam plan and click Lernprofil abgleichen. Wait for the upload queue to empty and the profile confirmation. Record the new mission count, not the existing total (old API fixtures may remain).
3. Open parent dashboard via the same file's link (reload clears in-memory login); sign in with disposable parent account, verify new missions and aggregated time/goals. Self-rated flashcards count toward sessions but not objective first-answer accuracy. Parent must see no raw answers, notes or private exam plan.
4. Sign in as the disposable learner in another browser and verify the pin, plan and review state were restored. Edit profile on two browsers without refreshing; stale writes must report conflict without overwriting. Export local progress before deliberately adopting cloud state.
5. On iPad: offline preview for learning UI and accessibility, then HTTPS test deployment after approval for complete device flow. File-origin login/persistence on iPad is not certified.
6. Send only PASS/FAIL and error text. Do not share passwords or real learning data. After acceptance, delete test accounts and synthetic history via admin, approve real account provisioning and separate HTTPS preview/release. Weekly email remains disabled.

Checks completed in development: JS syntax, bundle readback, client vocabulary payload and identity isolation with mock responses, production Spanish file hash unchanged. Actual browser and network tests are still pending. No send job configured.

## Browser acceptance — 2026-12-14
Project owner reported: PASS: Moonlight Academy V2 Acceptance Test. All eight checklist steps successful (test learner login, quiz, vocabulary mission, memory pin, exam plan, profile sync, parent login and new missions visible). Owner-reported acceptance; not an independently observed browser run. Cross-device restoration/conflict testing and iPad acceptance remain open. Production family account provisioning, test account cleanup and weekly email activation remain gated; main must not be changed before release approval.
