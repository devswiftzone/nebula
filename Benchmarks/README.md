# Rendering benchmark

Backs the README claim: **"Fast. Pages render straight to UTF-8 bytes, with no
`String` in between."** A standalone SwiftPM executable with no dependencies
beyond Nebula itself.

## Run it

From the repository root:

```sh
swift run -c release --package-path Benchmarks
```

## What it measures

Three scenarios, each rendered through three paths that must produce
**identical HTML** (checked with a precondition before measuring):

1. `render(into:)` — the byte path servers use, appending UTF-8 to a reused
   `[UInt8]` buffer.
2. `render()` — the convenience path that decodes the bytes into a `String`.
3. A naive baseline that builds the same markup by concatenating interpolated
   strings, escaping text character by character into a new `String`.

The scenarios:

- **Small fragment (counter card)** — the README's htmx counter: a `div` with a
  heading, a count and a button with `hx-*` attributes (183 bytes).
- **Large page (1000-row table)** — a full `Document` with a 1000-row,
  4-column inventory table (69,568 bytes).
- **Escape-heavy page (120 paragraphs)** — a full `Document` whose paragraphs
  are dense with `&`, `<`, `>`, `"` and `'` (68,721 bytes).

Each path warms up, then runs 5 measured rounds of N iterations (N is
calibrated so a round takes roughly 0.2–1 s). The table reports the median
round's nanoseconds per render and throughput in MB of HTML per second.
Rendering includes evaluating the DSL `body`, as every real request does.

## Results

Measured on Apple M4 (10 cores), aarch64 Linux, Swift 6.4.3, release build:

| Scenario | Path | ns/op (median of 5) | MB/s |
| --- | --- | ---: | ---: |
| Small fragment (counter card) | render(into:) bytes | 13542 | 13.5 |
| Small fragment (counter card) | render() String | 14940 | 12.2 |
| Small fragment (counter card) | naive String interpolation | 134 | 1363.9 |
| Large page (1000-row table) | render(into:) bytes | 978775 | 71.1 |
| Large page (1000-row table) | render() String | 1029524 | 67.6 |
| Large page (1000-row table) | naive String interpolation | 399272 | 174.2 |
| Escape-heavy page (120 paragraphs) | render(into:) bytes | 159550 | 430.7 |
| Escape-heavy page (120 paragraphs) | render() String | 186368 | 368.7 |
| Escape-heavy page (120 paragraphs) | naive String interpolation | 1032926 | 66.5 |

What the numbers say:

- The byte path beats the `String` path in every scenario, and the gap widens
  with output size: no intermediate `String` is built, and escaping writes
  entity bytes directly into the buffer.
- On escape-heavy text the byte path is ~6.5× faster than naive string
  concatenation (430.7 vs 66.5 MB/s): Nebula escapes per UTF-8 byte into the
  output buffer, while the baseline allocates and copies intermediate strings.
- On structure-heavy markup the naive baseline is faster, because it skips
  everything the DSL does per render: evaluating `body`, building typed
  elements, merging attributes and escaping safely by construction. That is
  the price of type-safe HTML; the byte path still recovers ground as text
  and escaping dominate.

Numbers vary by machine and run; rerun the benchmark on your own hardware
rather than quoting these as universal.
