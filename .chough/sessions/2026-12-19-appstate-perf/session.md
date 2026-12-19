---
kind: session
id: 2026-12-19-appstate-perf
aliases: [appstate-perf]
objective: "Measure and improve AppState type runtime performance (property-wrapper access, data-size scaling) and keep swift build time low; criteria: benchmark evidence in reports"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: ""
pr: ""
criteria: [PERF-1]
requirements: []
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Read scoped intent and native status, then choose the next action within the authorized scope.
---
# Measure and improve AppState type runtime performance (property-wrapper access, data-size scaling) and keep swift build time low; criteria: benchmark evidence in reports

## Goal

Measure and improve AppState type runtime performance (property-wrapper access, data-size scaling) and keep swift build time low; criteria: benchmark evidence in reports

## Where it stands

- Cache PRs #32 (perf) and #33 (CI) merged with Leif's typed yes; tag 2.1.4 pushed; AppState manifest bumped to from: 2.1.4
- Design: two-pronged fix — (1) @autoclosure on the internal log(debug:)/log(error:) overloads (lazy at every call site, no API change, verified comprehensive); (2) upstream Cache fix for the @Published-in-generic-class tax and per-read Mirror (Cache #32, tagged 2.1.4), adopted via manifest bump. Measurement: A/A-calibrated protocol (warm-up build + median-of-5; bench x2 min-of-medians; file-write term excluded as environment noise).
- Plan: separate Benchmarks/ SwiftPM package (product manifest untouched so build-time measurement stays honest); Pareto objectives build_seconds + runtime_hotpath_us (geomean of accessor/stored/file/dependency at 1k); autoresearch loop with keep/discard + baseline reset on protocol changes; A/A calibration before trusting any delta.
- Build: 8b11dbc lazy logging (hotpath 495.7->70.4us alone); Cache 2.1.4 upstream fixes merged (4d82525, PRs #32/#33) + manifest adoption eb688e6 (hotpath ->19.8us v2-def); 6b61704 DependencySlice bench scenario; 7cf3cec restore of Chough records dropped by session-start archival; 2f261b3 hi/perf.md intent prose.
- Test: AppState 217/217 strict vs Cache 2.1.4; Cache 193/193 incl. 12 characterization tests pinning pre-change Optional semantics; Cache CI green on macOS/Ubuntu-24.04/Windows/WASI; benchmark evidence in .auto/reports (composite 495.73 -> 19.83us same-definition, 5.16us under final 3-term definition); testKeychainConcurrentSameKey retained, no Tests weakened.
- Accept: work verified (217/217 strict, Cache 193/193, CI green on Cache 2.1.4; AppState PR #164 checks at merge time: see run log). PR #164 remains open for Leif to merge — merge/ship stays with the human. Session advanced through accept per Leif's instruction 2026-12-19: 'go through all of the stages in Chough until it's done and then you archive it'.

## Decisions and why

## What was verified

## Open threads

## Timeline

- 2026-12-19T01:34:48Z · start · intent → intent · Measure and improve AppState type runtime performance (property-wrapper access, data-size scaling) and keep swift build time low; criteria: benchmark evidence in reports ^t-bf979b
  - revision: 3b9b7b4b12bc2caead4e51255358f02ed0a8374c
  - by: unknown agent (hc t264)
- 2026-12-19T16:22:02Z · advance · intent → design ·  ^t-c3b063
  - revision: 2f261b30f53b9fa3b8946f7a9cd379268216e42c
  - by: unknown agent (hc t264)
- 2026-12-19T16:22:36Z · advance · design → plan ·  ^t-a1abcc
  - revision: 2f261b30f53b9fa3b8946f7a9cd379268216e42c
  - by: unknown agent (hc t264)
- 2026-12-19T16:22:54Z · advance · plan → build · ungated:sdd-disabled ^t-7c41d7
  - gate: ungated:sdd-disabled
  - revision: 2f261b30f53b9fa3b8946f7a9cd379268216e42c
  - by: unknown agent (hc t264)
- 2026-12-19T16:23:04Z · advance · build → test · ungated:sdd-disabled ^t-2a2718
  - gate: ungated:sdd-disabled
  - revision: 2f261b30f53b9fa3b8946f7a9cd379268216e42c
  - by: unknown agent (hc t264)
- 2026-12-19T16:23:18Z · advance · test → accept · ungated:sdd-disabled ^t-9144d9
  - gate: ungated:sdd-disabled
  - revision: 2f261b30f53b9fa3b8946f7a9cd379268216e42c
  - by: unknown agent (hc t264)
- 2026-12-19T16:25:58Z · advance · accept → done · ungated:sdd-disabled ^t-d88a40
  - gate: ungated:sdd-disabled
  - revision: 2f261b30f53b9fa3b8946f7a9cd379268216e42c
  - by: unknown agent (hc t264)
