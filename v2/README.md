# Moonlight Academy — V2 foundation (development)
Not a production release. The existing site is intentionally unchanged.
## Preview locally
From the repository root run `python3 -m http.server 8000`, then open http://localhost:8000/v2/ . Do not open the HTML as a file, because JSON modules require HTTP.
## Tests
Run `node --test v2/engine.test.js` with Node.js 20+. Initial engine assertions and JS syntax were checked during development; the saved Node test suite still needs an independent run. Actual iPad/Safari and end-to-end UI testing are pending.
## Design
Moonlight palette; Cormorant Garamond / DM Sans declared, system fallback currently used until licensed font files are bundled. All content is generic; no family data in Git.
## Learning packs
Add a JSON file in packs and register its filename in packs/catalog.json. Pack fields: schemaVersion=1, id, version, subject, title, language, topics, questions, vocabulary. Topics have id/title/subtitle/minutes/lesson/audio. Questions have id/topicId/prompt/answers/options/explanation/audio. Vocabulary entries have id/term/meaning/language. The first Spanish pack migrates 114 existing questions and 34 words; a small biology demo proves extensibility. The format is provisional and validated by engine.js.
## Scope and gaps
Implemented: theme foundation, catalog, lessons and speech synthesis, quiz with time or score goal, five vocabulary modes, review due dates, pinned lessons, local progress/export and basic priority-based daily planner. No cross-device sync; vocabulary review state currently shared across modes; session time is elapsed time, not measured active time. Free-form answers, cloze/context vocabulary, full memory hooks, confidence check, adaptive exam plan, alternate explanations, offline caching, import, native iPad and secure parent dashboard/report still pending. No actual learner records or recipient addresses in repo. Do not merge until acceptance and review.
