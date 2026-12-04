# Eval3 operator cheatsheet

Run from `MARMoT/eval3` on the login node. Examples use registered architecture model `A6-L3-A64L32-H4D768`. Confirm it resolves with `make list`; substitute another registered alias when appropriate. Do not execute every example as a single script. A star in `make help` means frequently useful, not shell syntax.

| Goal | Command | Effect |
|---|---|---|
| See commands | `make help` | Read only |
| Audit snapshots | `make inspect-training-status` | Read only; queries Slurm |
| Find new/stale evaluations | `make inspect-evaluate-now` | Recommendation, not submission |
| Compare registration | `make inspect-ready-mismatch` | Read only |
| Preview ready list | `make models-ready-preview` | Read only |
| Refresh ready list | `make models-ready` | Replaces list |
| Find model paths | `make list` | Read only |
| Check progress | `make status` | Live and archived planned artifacts; may cache indexes and clear stale flags |
| Check jobs | `make squeue` | Own Slurm jobs only |
| Accept tasks | `make A6-L3-A64L32-H4D768 mk-tasks-force` | May replace selection |
| Plan | `make A6-L3-A64L32-H4D768 mk-calls` | Generated artifacts |
| Start evaluation | `make A6-L3-A64L32-H4D768 infer-score` | Submits jobs; only with nonempty fresh inference calls |
| Start fresh model | `make A6-L3-A64L32-H4D768 mk-infer-score-force` | May accept tasks and submits; only when inference remains |
| Resume | `make A6-L3-A64L32-H4D768 continue-eval` | Replans and may submit |
| Score only as needed | `make A6-L3-A64L32-H4D768 score-if-needed` | May reuse old plan; scoring only, no continuation |
| Start all | `make infer-score-all` | All registered aliases; may submit unnecessary work; prefer selective continuation |
| Convert scores | `make sacre-tsv-all` | Per-model TSVs; can delete invalid reports |
| List TSVs (not coverage validation) | `make list-tsv-all` | Read only |
| Preview archive | `make evaluation-archive MODEL=A6-L3-A64L32-H4D768 DRY_RUN=1` | No packing/deletion |
| Pack one | `make evaluation-archive MODEL=A6-L3-A64L32-H4D768` | Keeps originals |

## Quick routine

```sh
# Optional readiness audit; each command repeats the scan.
make models-ready-preview
# Update registration only when needed and coordinated.
make models-ready
make list
make status
make squeue
```

For a newly registered, quiescent model with no accepted task list:

```sh
make A6-L3-A64L32-H4D768 mk-tasks-force
make A6-L3-A64L32-H4D768 mk-calls
```

For an existing, quiescent model with an accepted task list and loose artifacts:

```sh
# Replan and submit only the next required inference or scoring stage.
make A6-L3-A64L32-H4D768 continue-eval
make squeue
```

For a fresh plan with nonempty inference calls, `make A6-L3-A64L32-H4D768 infer-score` is also available. Do not use it to restart a completed model. For a selected batch (each model must be quiescent):

```sh
make continue-all CONTINUE_MODELS="A6-L3-A64L32-H4D768 G2A4-L3-G32L32-H4D512"
```

After jobs finish, verify planned counts and preserve existing valuable TSVs before rebuilding:

```sh
make status
module load cray-python
make sacre-tsv-all
make list-tsv-all
```

For each intended model, check that tests are nonzero and match hypotheses and SacreBLEU counts, and that both remaining-work columns are zero. A zero-test plan is not evidence of successful evaluation. Status counts existence, not scientific validity; `list-tsv-all` checks only whether reports contain data rows.

Restore archived loose artifacts before replanning or scoring. Do not repeat task acceptance for a curated selection. A completed model need not be submitted again. For a 170-task proxy model, 131 tests is the usual observed count; inspect unexpectedly small or different plans before running.

## Where to look

Relative to `<collection>/<alias>/mammoth`:

| File or directory | Meaning |
|---|---|
| `train.yaml`, `model_best*`, `train.*.out/err` | Training inputs and evidence |
| `evaluation/inf_tasks.txt.input`, `inf_tasks.txt` | Proposed and accepted tasks |
| `evaluation/testing.out`, `testing.err` | Planning diagnostics |
| `evaluation/tasks/plan.out`, `calls*.out`, `*.inf` | Planned cases, remaining calls, durable tasks |
| `evaluation/configs/` | Inference YAMLs |
| `evaluation/hypotheses/`, `scores/` | Outputs and metric files |
| `evaluation/logs/`, `flags/` | Job diagnostics and state |
| `evaluation/reports/sacre.tsv` | Per-model normalized scores |

## Stop before doing these

Resetting plans, changing proxy selection, replacing training YAMLs, moving artifacts, restoring archives or deleting original directories all require a quiescent affected model. Check actual jobs (including other users and continuations), not only flags. `make A6-L3-A64L32-H4D768 reset-plan` preserves hypotheses and scores; it does not invalidate stale outputs. See [SURVIVAL-GUIDE.md](SURVIVAL-GUIDE.md).


## Concrete inspection example

```sh
make A6-L3-A64L32-H4D768 list-eval-files
make A6-L3-A64L32-H4D768 which-mammoth
```

The first command expects an existing evaluation logs directory and reports loose files only; it uses legacy zero-shot suffix labels. The second may write backend selection metadata. `make status` is archive-aware; its first scan may be slow, subsequent scans reuse unchanged archive indexes. See [VALIDATION.md](VALIDATION.md) for the acceptance procedure and limits of testing.

## Add a model collection

Add a PyTorch collection in `include/mk-model.mk` (replace the illustrative directory with an existing collection):

```makefile
EXTRA_PYTORCH_ROOTS += /scratch/project_462001509/members/tiedeman/MARMoT/models/new-experiments
```

Each root must contain `<alias>/mammoth/`, with `model_best*` and the training files inside `mammoth`. Use absolute, distinct, non-overlapping roots without whitespace or trailing slashes. Model directory names must be globally unique. Then run:

```sh
make models-ready-preview
make models-ready
make list
```

The preview scans all configured automatic roots; missing roots or duplicate directory aliases cause the audit to fail without replacing `models.ready`. Existing aliases resolve under `NMODELS`, then `PMODELS`, then added PyTorch roots. Added xtransformers roots use `EXTRA_XTRANSFORMERS_ROOTS` and still require explicit `MODEL_<alias>` and `MANUAL_MODEL_ALIASES` declarations. Do not enable automatic registration for legacy xtransformers merely by adding its root. Persist configuration in the shared checkout used by continuation jobs; command-line overrides are for inspection/testing, not a durable scheduler configuration. Verify filesystem permissions and container mounts if the collection is outside the two currently bound projects. The specialized `bleu` and `chrf` HPO tables still use `PMODELS` only.
