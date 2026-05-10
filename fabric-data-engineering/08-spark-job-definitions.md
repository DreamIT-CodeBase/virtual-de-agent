# Apache Spark Job Definition (SJD)

## Concept
A **Spark Job Definition** is a Fabric code item to submit **batch or streaming** jobs to a
Spark cluster. You upload compilation outputs (e.g., `.jar` from Java/Scala, `.py` for Python)
plus optional reference libraries and command-line arguments.

Required:
- A **main definition file** (binary or script).
- A **default lakehouse** associated with the SJD (serves as default file system for relative paths).

NotebookUtils' notebook utilities (`mssparkutils.notebook.*`) do NOT apply inside SJDs.

## Lifecycle
1. Create SJD item (workspace → New item → Apache Spark Job Definition).
2. Upload main file + optional reference files / libraries.
3. Set arguments, default lakehouse, environment (libraries + Spark properties).
4. Submit (manual / scheduled / via REST API / via pipeline activity / via Git deployment).
5. Monitor in Monitoring hub.

## REST API (Spark job definition)
The Items REST API + Spark job definition API let you create, update, run, and monitor SJDs.
Service principals are supported for unattended scenarios.

## Source control / Git integration
SJD items can be tracked in a Git repo via Fabric Git integration. Definition + uploaded
files participate in commits.

## Related files in this knowledge base
- File 07 — Spark runtime / pools that SJDs run on.
- File 09 — Environments (libraries + Spark properties attached to SJDs).
- File 11 — Livy API alternative for batch submission.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/spark-job-definition
