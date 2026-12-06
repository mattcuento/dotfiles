---
name: termviz
description: |
    Chart benchmark results and observability time series in the terminal, in Rex panels (split, floating layer, tab) as pixel charts or as text anywhere. Use for: metric time series (Datadog via the Datadog MCP tools, Prometheus, logs, benchmark event streams) with resampling to p50/p99 per interval, bands, rates, gaps, SLO lines and deploy markers; comparing benchmark arms (baseline vs candidate, branch vs main) with error bars and % deltas; scaling sweeps; latency distributions and percentile tables; live charts of a running benchmark. Trigger when the user asks to chart, plot, graph, visualize or eyeball data or results; proactively after a benchmark comparison or metrics query whose numbers read better as a chart; and BEFORE writing benchmark result rows or saving Datadog query output, so the data is saved in a format the charts read directly.
metadata:
    author: matt
    version: 1.3
---

# termviz: benchmark and observability charts in the terminal

Scripts in `~/.claude/skills/termviz/scripts/` (`V=~/.claude/skills/termviz/scripts`):

- **`tviz KIND DATA... [options]`** draws one chart. Pixel chart sized to the pane in Rex; plain text
  in your Bash tool (paste it into replies); `--out FILE.png` saves a 1600x900 PNG. uv script: the first
  run installs matplotlib + plotext (~20 s).
- **`rexviz [panel options] KIND DATA... [tviz options]`** opens tviz in a Rex panel; returns JSON
  `{block_id, layer_id, status}` where `status` is the panel's first status line or its error.
- **`bench-rows [LABEL=]FILE...`** converts harness/metrics output into tidy CSV (one row per measurement,
  plus a `source` column per file): CSV/TSV, JSON records/JSONL, Datadog output, and any shape an
  installed adapter knows (`bench-rows --list`; see "Adapters" below).

Rendering stack: matplotlib for pixel charts (real time axes, bands, error bars, log scales); plotext
for text charts (no bands or error bars; tviz lists those under the chart instead).

## Data contract: what to save so it charts directly

Save results as files, never only in your context. One row per measurement, long format:

| Data | Shape | Notes |
| --- | --- | --- |
| Time series | `ts,series,value` (or `ts,metric_a,metric_b`) | ts ISO 8601 or epoch s/ms/us/ns in a column named `ts`/`time`/`timestamp`/`*_at`/`*_ts` |
| Event stream (one row per query/request) | `ts,arm,latency_ms[,status,...]` | `--resample 10s --agg p99` turns it into a series |
| Arms with repeated runs | `arm,workload,run,p50_ms,p99_ms,qps` | repeated rows per (arm, x) = runs: `--err ci95` |
| Sweep | `arm,concurrency,run,qps` | `--logx` |
| Distribution | `arm,latency_ms` per query | `stats`, `pctl` |
| Gaps (unsupported cell, failed run) | keep the row with an empty value | drawn as `n/a` or a gap, never 0 |

Already in this shape, no conversion needed: a harness CSV with one row per query/request, and
Datadog MCP output saved verbatim (see below). Use `bench-rows` for nested summaries (per-workload
percentile reports, eval JSON) that an adapter covers. When a harness has a structured output flag
(`--out`, JSON), use it instead of scraping logs. Keep the rows next to the raw logs and plots.

**Adapters.** Tool-specific shapes stay out of this skill: another skill ships them as
`<skill>/termviz-adapters/*.py` (also `$TERMVIZ_ADAPTERS`, `--adapters DIR`). Each module defines
`ADAPTERS = [{"name": ..., "detect": fn(path, text) -> bool, "rows": fn(path, text) -> iterable of dicts}]`.
`bench-rows` tries adapters first, then the built-ins; `bench-rows --list` shows what's installed.
For a one-off shape, flatten it with jq or a short script instead of writing an adapter.

**Several files = several arms.** `tviz stats main=a/results.csv cand=b/results.csv ...` adds a
`source` column (label from `LABEL=`, else the file stem, or the parent directory when the stem is
generic like `results`/`report`/`data` or shared by several files) and uses it as the series; deltas compare each arm against the first or `--baseline`
within the same group.

**Filter before you combine.** `--where COL=VAL` (`!=`, `a|b|c`) keeps matching rows. When several
rows share an x, tviz combines them (`--agg`, default sum for bars, mean for lines) and says so under
the chart and in the status line. That note usually means a missing filter, e.g. a report with `cold`, `warm`
and `all` rows per workload needs `--where cache=warm`.

## Time series

```sh
$V/tviz line metrics.csv -x ts -y p99_ms -g host --hline 50 --vline "2026-12-06T12:45=deploy" --title "p99 (ms)"
$V/tviz line events.csv -x ts -y latency_ms -g arm --resample 10s --agg p99 --title "p99 per 10s (ms)"
$V/tviz line events.csv -x ts -y latency_ms -g arm --resample 10s --agg p50 --band p5-p99 --relative --title "..."
$V/tviz line counters.csv -y requests_total --rate --rolling 5 --title "requests/s"
$V/tviz area events.csv -x ts -y latency_ms --resample 1s --agg rate --title "queries/s"
```

| Option | Use |
| --- | --- |
| `--resample DUR` + `--agg` | bucket by 500ms/10s/1m/1h; agg `mean`(default) `p50 p90 p95 p99 p999 max min sum count rate`(events/s) |
| `--band LO,HI` / `--band p5-p95` | shaded range: two columns, or with `--resample` a percentile range from each bucket |
| `--relative` | x = seconds since each series' start: overlay benchmark runs that ran at different times |
| `--rate` | monotonic counter to per-second rate; counter resets dropped |
| `--rolling N` | moving average after resampling |
| `--last N` | most recent N points per series |
| `--hline V`, `--vline X[=label]` | SLO/threshold; deploy, incident, config change, phase boundary |
| `--logy` | metrics spanning orders of magnitude |

Missing data breaks the line (a step over 3x the median interval). `--no-gaps` bridges it instead.
Timestamps show in local time. One metric per chart: put metrics with different units in separate
panels (see Dashboards) rather than on one axis.

## Datadog

Use the Datadog MCP tools for data, then chart with tviz. (`get_widget` and the Datadog
visualizations skill render charts in Claude's UI, not in a terminal pane.)

1. Load the `datadog/metrics` skill as that server requires; find metric names with `search_datadog_metrics`.
2. Query with `get_datadog_metric`, shaped for charting:
   - `raw_data: true`: exact points, compact (values come as one comma-separated string per series).
   - Size it: points per series = range / `interval` (ms). Aim for 100-500 (1h at `interval: 15000`
     gives 240). Raise `max_tokens` (cap 20000) if needed.
   - Bound the series: grouped queries (`by {host}`) can return dozens. Use a narrower `by {}`, filters,
     or a formula `top(query0, 10, 'mean', 'desc')`. A `WARNING ... Emitted 6 of 82 series` means
     the result was truncated: narrow the query and re-run; don't chart a partial set as if complete.
   - Binned output (`raw_data` false/omitted) also works: avg line with a min-max band. It's ~20 points
     per series and much more verbose per point, so prefer raw for charts.
3. Save the tool result **verbatim** with the Write tool, including the `<JSON_DATA>` tags if that's
   simpler, to a file such as `$SCRATCH/dd_<metric>.json`. Copy, don't retype or edit numbers.
4. Chart it. Series names come from scope (`host:a` becomes `a`) or expression; the unit becomes the y label:
   ```sh
   $V/rexviz --replace --label "chart: cpu by az" line $SCRATCH/dd_cpu.json --title "system.cpu.user by AZ"
   ```
   For a CSV copy alongside benchmark artifacts: `$V/bench-rows dd=$SCRATCH/dd_cpu.json > dd_cpu.csv`.

To compare a benchmark window against production, query Datadog for the same window, save both,
and use `--relative` or `--vline` for the benchmark's start and end.

## Benchmarks

```sh
$V/tviz stats  main=A/results.csv cand=B/results.csv -y latency_ms -g workload --where cache=warm
$V/tviz pctl   main=A/results.csv cand=B/results.csv -y latency_ms --where workload=search --logy --title "search latency (ms)"
$V/bench-rows main=A/report.json cand=B/report.json > rows.csv     # needs an adapter for report.json
$V/tviz bar    rows.csv -x workload -y p99 --where cache=warm --delta --title "p99 (ms), warm cache"
$V/tviz bar    runs.csv -x workload -y p99_ms -g arm --err ci95 --delta --baseline main --note "main@abc vs cand@def · n2-std-16 · 3 runs"
$V/tviz line   sweep.csv -x concurrency -y qps -g arm --err std --logx --higher-better --title "throughput vs concurrency"
$V/tviz scatter runs.csv -x run -y p99_ms -g arm --title "p99 per run (ms)"      # run-to-run noise
```

- `stats`: n, mean, std, min, p50, p90, p99, p99.9, max, plus Δ vs baseline. Paste it in replies with the chart.
- `pctl`: percentile on x with the tail stretched (p50, p90, p99, p99.9 equally spaced); shows tail regressions.
- `--delta` labels each bar with % change vs the baseline arm. Green means better, red worse, gray under 1%.
  Lower is better by default; pass `--higher-better` for qps, throughput and recall.
- `--err ci95|std|minmax` over repeated runs; ci95 uses t-values, so n=3 bars are wide on purpose.
- Keep unsupported cells as rows with no value: drawn as `n/a`, never zero.
- Save durable plots next to the rows and logs with `--out` and a `--note` naming revisions, host and n.

## Rex panels

```sh
$V/rexviz --replace --label "chart: p99" line events.csv -x ts -y latency_ms -g arm --resample 10s --agg p99
$V/rexviz --where below --ratio 35 --replace --label "chart: live qps" \
  area --cmd "cat /tmp/bench/events.csv" -x ts -y latency_ms --resample 1s --agg rate --last 300 --watch 2
```

| Panel option (before KIND) | Meaning |
| --- | --- |
| `--where right` (default) `\| left \| below \| above` | split beside your pane; `below` suits wide time series |
| `--where float [--bounds X,Y,W,H]` | floating layer, window fractions (default `0.50,0.06,0.48,0.62`) |
| `--where tab` | new tab named `--label`; base of a dashboard |
| `--ratio PCT` | split size (default 45) |
| `--label TEXT` + `--replace` | stable label per chart; `--replace` closes the previous one; use both when iterating |
| `--anchor BLOCK` | split beside another panel (a returned `block_id`) |
| `--focus` | take focus (default: keep it, except tabs) |

Panels wait for the pane's real size, redraw on resize, reload on `r`, close on `q`. Check `status`;
on `tviz: error: ...` fix the arguments and rerun with `--replace`. `--watch N` re-reads the file or
re-runs `--cmd` every N seconds (live benchmarks: have the harness append rows to a CSV). Leave panels
open and tell the user `q` closes them.

**Dashboards**: one metric per panel, built from returned IDs:
```sh
d=$($V/rexviz --where tab --label "dash: p99" line ev.csv -x ts -y latency_ms -g arm --resample 10s --agg p99 | jq -r .block_id)
$V/rexviz --anchor "$d" --where below --label "dash: qps" area ev.csv -x ts -y latency_ms -g arm --resample 10s --agg rate
$V/rexviz --anchor "$d" --where right --label "dash: cpu" line $SCRATCH/dd_cpu.json
```

## Option reference

Data: `-x`, `-y A,B`, `-g COL[,COL]`, `-z`, `--where COL=VAL`, `--format`, `--sep`, `--last N`, multiple `[LABEL=]FILE`.
Time: `--resample`, `--agg`, `--band`, `--rate`, `--rolling`, `--relative`, `--no-gaps`, `--vline`, `--hline`.
Runs and comparison: `--agg`, `--err std|minmax|ci95`, `--delta`, `--baseline`, `--higher-better`.
Axes: `--logx`, `--logy`, `--ymin/--ymax`, `--bins`, `--top`, `--sort`, `--max-series N` (default 10; the footer says when series were dropped), `--cmap`.
Labels: `--title` (always, with units), `--xlabel`, `--ylabel` (defaults to the Datadog unit), `--note`.
Output: `--render auto|kitty|text`, `--theme`, `--width/--height`, `--out FILE.png`, `--hold`, `--watch S`, `--cmd`.
Kinds: `line area scatter bar barh hist pctl heatmap stats spark table`.

## Gotchas

- Sizing: Rex panes start at 80x24 and get their real size ~200 ms later; tviz waits for it. Each pixel draw
  logs `{rows, cols, png_w, png_h}` to `~/.cache/termviz/draw.log`; compare with `rex block call -b BLOCK size`.
- In-pane images render at 2x (`TVIZ_SCALE`) with a transparent background; `--out` PNGs are opaque.
- Inline text charts: `--height 12-16`, `COLUMNS=90-100`.
- `rex capture` can't see pixel charts; Read an `--out` PNG to check a chart yourself.
- On a remote machine, copy result files back (`rex cp`, `scp`) and chart locally.
