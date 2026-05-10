# Apache Spark Advisor

## What it is
Real-time advisor integrated with Impulse that analyzes Spark commands run from a
Fabric Notebook and surfaces optimization suggestions, error analysis, and root-cause
hints. Output appears as **Info / Warning / Error** advice in cell output.

## Built-in patterns (examples)

### Inconsistent results from `randomSplit`
- `randomSplit()` is equivalent to multiple `sample()` calls; each refetches and re-sorts.
- Distribution and sorting changes can cause duplicates/missing values.
- **Fix**: `cache()` the DataFrame, repartition by deterministic columns, or apply aggregates
  (`groupBy`) before split.

### Table/view name collision
- A table and a view share a name. Queries return the **view** regardless of which was created first.
- **Fix**: rename one.

### Unable to recognize a hint
```scala
spark.sql("SELECT /*+ unknownHint */ * FROM t1")
```

### Unable to find specified relation in hint
```scala
spark.sql("SELECT /*+ BROADCAST(unknownTable) */ * FROM t1 INNER JOIN t2 ON t1.str = t2.str")
```
Verify spelling and scope.

### Hint suppressed by another hint
```scala
spark.sql("SELECT /*+ BROADCAST(t1), MERGE(t1, t2) */ * FROM t1 INNER JOIN t2 ON t1.str = t2.str")
```

### Suggest enabling `spark.advise.divisionExprConvertRule.enable`
Reduces rounding-error propagation:
```
"t.a/t.b/t.c"  →  "t.a/(t.b * t.c)"
```

### Suggest enabling `spark.advise.nonEqJoinConvertRule.enable`
Converts `OR`-condition joins to **SMJ** or **BHJ** for performance.

### Native Execution Engine fallback alerts
- When an operator falls back to JVM Spark instead of NEE, Advisor shows an alert in the
  notebook cell.
- Lets you spot unsupported operators / configurations and adjust.

## User experience
- Advice rendered in **cell output** under a banner with severity icon.
- Three severities: **Info** (green), **Warning** (orange), **Error** (red).

## Spark Advisor settings
- Per-Notebook level UI to toggle Advisor on/off.
- Choose to show or hide specific advice categories.
- Configurable per workspace.

## Where Advisor surfaces
- Cell output during execution.
- Spark UI / Spark History Server tabs.
- Monitor Hub job detail pages.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/spark-advisor-introduction
