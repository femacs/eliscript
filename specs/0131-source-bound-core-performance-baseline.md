# 0131: Source-bound Core Performance Baseline

- Status: Stable
- Implementation: Implemented
- Date: 2026-09-07
- Depends on: 0033 Build Phase Timings,
  0103 Transient Bulk Builder Performance,
  0105 Emacs Analysis Performance Reinvestment,
  0109 Self-hosted Build Decision Reports,
  0129 Worker Lifecycle Soak and Recovery

## Summary

Eliscript maintains one source-bound benchmark corpus for the compiler, project
builder, Emacs worker, and a representative persistent-data workload. The
corpus preserves three independent process runs, correctness identities, raw
within-run samples, reference-host metadata, fixed regression budgets, and a
SHA-256 inventory of every source that determines the measurements.

Regression budgets were selected only after a three-run pilot on the declared
reference machine. They are fixed in source and cannot be derived from the
report under validation. The default suite validates the committed report and
its current source identity without rerunning wall-clock measurements. This
completes M12-05; it does not replace the separate performance requirements for
Emacs acceleration or persistent collection algorithms.

## Corpus

Every baseline run executes in a fresh Bun process and contains four groups.

### Compiler

The runner dynamically loads the generated self-hosted compiler, then compiles
all 13 maintained `bootstrap/compiler/*.eli` sources with Source Maps. It
records module-load time, the first complete corpus, and seven warm corpus
samples after two warmups. Every output contributes to a byte count and
SHA-256 digest; all warmups and samples must reproduce the cold result.

### Project Build

The runner copies the real four-module standard-library command-line example
to a temporary root. It measures one clean build, seven no-op builds, and seven
entry-only changes. Build reports must identify exactly four compiled modules
for the clean build, four reused modules for every no-op build, and one compiled
plus three reused modules for every incremental build. Temporary sources and
artifacts are removed after each run.

### Emacs Worker

The runner invokes the maintained real Emacs-to-Bun worker benchmark with a
10,000-value workload and ten operation rounds. It records compile, startup,
cold end-to-end, and seven warm end-to-end samples. The worker result must equal
the Emacs Lisp reference before any timing is accepted, and the report retains
worker execution plus transport and client timing segments.

### Persistent Workload

The runner constructs a 100,000-element persistent Vector through public
`into`, then computes `frequencies` over 1,000 keys. This exercises protocol
dispatch, reduction, transient HAMT construction, and persistent completion.
The first result and seven warm samples after two warmups must have the same
count, boundary values, and deterministic value hash.

## Measurement Protocol

The maintained baseline uses these fixed parameters:

| Parameter | Value |
| --- | ---: |
| Independent process runs | 3 |
| Warmup rounds | 2 |
| Timed samples per warm path | 7 |
| Worker input values | 10,000 |
| Worker operation rounds | 10 |
| Persistent workload values | 100,000 |
| Persistent workload keys | 1,000 |

The report-level sample for a warm path is the median of its seven within-run
samples. The report then records the minimum, median, maximum, and
maximum-to-minimum ratio across the three independent runs. Correctness is
evaluated before threshold decisions. A non-finite or non-positive timing,
wrong sample count, changed output identity, changed build decision, or changed
workload result invalidates the report.

## Reviewed Budgets

The original Apple M5 Max arm64 reference host is no longer available. On
2026-12-15 the user authorized moving the report's host architecture to the
available Intel x86_64 macOS 26.7.3 host (Darwin 25.6.0, Bun 1.4.5, GNU Emacs
32.0.50), retaining the same corpus, three-process protocol, warmup and sample
counts, correctness checks, source inventory, and report path. A fresh
three-run baseline was measured on that x64 host: cross-run medians and
maximums were compiler cold corpus 652.3/724.5 ms, warm corpus 276.5/364.2 ms,
clean build 65.5/124.2 ms, no-op build 18.5/30.8 ms, incremental build
23.8/30.7 ms, worker startup 131.5/167.1 ms, worker cold end-to-end
33.4/41.6 ms, worker warm end-to-end 4.9/5.9 ms, workload cold 41.1/42.4 ms,
and workload warm 12.4/12.7 ms (a preceding shared-host baseline recorded
higher medians under unrelated system load: cold corpus 892.6 ms, clean build
109.5 ms, worker startup 129.3 ms). The following reviewed budgets retain
headroom for ordinary host variation on the new x64 reference host while
rejecting material regressions:

| Metric | Median maximum | Any-run maximum | Spread maximum |
| --- | ---: | ---: | ---: |
| Compiler module load | 8 ms | 15 ms | 4.00x |
| Compiler cold corpus | 1300 ms | 1800 ms | 2.50x |
| Compiler warm corpus | 650 ms | 900 ms | 2.50x |
| Clean project build | 250 ms | 1000 ms | 6.00x |
| No-op project build | 45 ms | 65 ms | 2.50x |
| Incremental project build | 50 ms | 70 ms | 2.50x |
| Worker startup | 200 ms | 300 ms | 2.50x |
| Worker cold end-to-end | 60 ms | 90 ms | 2.50x |
| Worker warm end-to-end | 12 ms | 18 ms | 2.50x |
| Persistent workload cold | 80 ms | 120 ms | 2.00x |
| Persistent workload warm | 30 ms | 45 ms | 2.00x |

For review continuity, the previously retained arm64 reference-host budgets
superseded by this authorized x64 re-baseline were:

| Metric | Median maximum | Any-run maximum | Spread maximum |
| --- | ---: | ---: | ---: |
| Compiler module load | 8 ms | 15 ms | 2.00x |
| Compiler cold corpus | 200 ms | 300 ms | 1.50x |
| Compiler warm corpus | 125 ms | 180 ms | 1.50x |
| Clean project build | 25 ms | 40 ms | 2.00x |
| No-op project build | 4 ms | 8 ms | 2.50x |
| Incremental project build | 5 ms | 10 ms | 2.50x |
| Worker startup | 35 ms | 60 ms | 2.00x |
| Worker cold end-to-end | 20 ms | 35 ms | 2.00x |
| Worker warm end-to-end | 6 ms | 10 ms | 2.00x |
| Persistent workload cold | 35 ms | 60 ms | 1.75x |
| Persistent workload warm | 25 ms | 40 ms | 1.75x |

A metric passes only when all three constraints pass. Changing a budget is a
contract change: it requires a written rationale, a new three-run baseline,
and review of correctness and source identity. The historical arm64 budgets
are preserved in the Git record before this host-architecture revision; a
slower unsupported host does not justify rewriting a retained reference result
without the same recorded contract update.

## Source Binding

The source inventory includes the Emacs seed compiler, every self-hosted
compiler source, the self-hosted build hosts, the real four-module build
corpus, the complete core runtime, worker runtime and Emacs client, worker
fixture, and benchmark runner. Each file has an individual SHA-256 digest, and
the ordered inventory has an aggregate SHA-256 digest.

Default tests recompute this inventory. A valid-looking report with a changed
aggregate digest, changed file bytes, missing run, altered threshold, altered
summary, inconsistent result identity, or failed decision is rejected.

## Commands and Artifacts

Generate a reviewed report with:

```sh
bun run benchmark:core -- \
  --output benchmarks/core-performance-macos-arm64.json
```

The command rebuilds the self-hosted compiler before starting three fresh
measurement processes. The retained JSON report is the machine-readable
artifact; this specification and `benchmarks/README.md` are the human-readable
methodology.

## Compatibility Freeze

The version 1 four-workload corpus, three-process measurement protocol,
warmup/sample counts, correctness identities, environment metadata, raw
samples, source binding, and stale-report rejection are stable. The report
path keeps its historical `macos-arm64` filename while the host metadata and
budgets record the current x64 reference host. Additional host baselines may
be added separately, but they cannot weaken or overwrite the retained
reference-host thresholds without a new reviewed contract and measurements.

## Acceptance Criteria

- **CPB-01:** One command measures compiler, build, worker, and persistent-data
  workload paths without an application framework.
- **CPB-02:** The report contains exactly three independent process runs, two
  warmups, and seven warm samples per measured path.
- **CPB-03:** Compiler output bytes and digests are identical across every
  cold, warmup, sample, and process run.
- **CPB-04:** Clean, no-op, and incremental builds report exact compile and
  reuse decisions for the real four-module project graph.
- **CPB-05:** Worker output equals its Emacs Lisp reference before cold and warm
  end-to-end timings are retained.
- **CPB-06:** The persistent workload uses protocol-driven public operations,
  transient construction, and a deterministic correct result.
- **CPB-07:** Every metric passes fixed median, any-run, and spread budgets that
  were selected after three stable pilot runs.
- **CPB-08:** The report records platform, architecture, operating system, Bun,
  and Emacs identities plus every raw timing sample.
- **CPB-09:** The retained report is bound to all measurement-defining sources
  and stale or tampered evidence fails the default suite.
- **CPB-10:** No UI framework, bundler, publisher, site generator, hosting
  system, or development server contributes to implementation or evidence.
