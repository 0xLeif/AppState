---
hi: 1
families: [PERF]
---

# Perf

## Intent

<!-- What is this for, and what should it feel like? Write it as a person. -->

AppState's property-wrapper types should be fast to use, and I want to know how
fast or slow they actually are, with different data sizes — "I also wanna look
into the AppState types and using them and seeing how fast or slow they are and
different data or stuff" (Leif, 2026-12-18). A performance claim without
benchmark evidence is a guess: the harness in `Benchmarks/` measures the real
paths, and the reports carry the numbers.

## Criteria

- **PERF-1**  AppState property-wrapper types are measurably fast across data sizes, and every performance claim is backed by benchmark evidence in the reports
