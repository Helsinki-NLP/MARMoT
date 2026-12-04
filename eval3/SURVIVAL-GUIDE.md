# Eval3 survival guide

This is the exceptional-workflow companion to [README.md](README.md). Do not treat repair commands as routine steps. Before changing an evaluation, identify its model directory, current plan, snapshot, job IDs, owners and archive state. Stop or wait for all affected producers, including dependent continuations and shared workers. Preserve evidence and a backup; never delete training checkpoints merely because evaluation is incomplete.

## i. Incomplete or premature models

Choose the diagnostic appropriate to the question: `make inspect-training-status`, `make inspect-not-ready`, `make inspect-training-review` or `make inspect-evaluate-now`. Each repeats the expensive scan. To save one audit for inspection, run `make --no-print-directory -s inspect-training-status-tsv > training-status.tsv`. The inspector's NO means active training or no best checkpoint; REVIEW means uncertain termination; YES means eligible, not necessarily complete or scientifically adequate. `KEEP_EXCLUDED` means already absent from the ready list; `REMOVE_FROM_READY` recommends exclusion, not deletion. `REEVALUATE_NOW` means the first hypothesis is at or before training end plus the margin, or predates the best checkpoint. `KEEP_EVALUATION` only means no detected timing problem. The older `make stale-hypotheses` compares loose files only.

The audit is heuristic: job IDs can collide across clusters, pending training without logs can be missed, file timestamps can be copied or changed, and log evidence may be incomplete. A timeout can leave a valid snapshot. Check training logs and Slurm accounting when uncertain. The default margin can be overridden with `TRAINING_STATUS_MARGIN=3600` (seconds). Never use a recommendation as an automatic deletion instruction.

To exclude models, back up `models.ready`, review `make models-ready-preview`, then `make models-ready`. For a deliberate manual exclusion, edit the list after coordination; automatic refresh can re-add it. `models.dropped` is not a persistent exclusion policy in the inspected registration code. Manual aliases are independent. Registration changes do not cancel existing jobs.

For stale hypotheses, quarantine affected hypotheses and corresponding scores outside the active evaluation tree after stopping jobs; preserve their original names, checkpoint evidence and plan. Also quarantine stale summary TSVs and archives if they could be mistaken for current results. A fresh plan alone does not regenerate line-count-complete hypotheses or large score files. No automatic safe stale-output deletion target is supplied. Verify the new checkpoint, then replan and run only affected models.

## ii. Archiving and restoration

Archive only quiescent models after checking TSV completeness. The commands operate on `<HPO_ROOT>/<alias>/mammoth/evaluation`. Single-model archive and restore infer the root from the directory name unless HPO_ROOT is supplied. Bulk and explicit-directory commands retain their single-root scope. Example:

```sh
make evaluation-archive MODEL=A6-L3-A64L32-H4D768 HPO_ROOT=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture DRY_RUN=1
make evaluation-archive MODEL=A6-L3-A64L32-H4D768 HPO_ROOT=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture
# Only after independent verification and backup:
make evaluation-archive MODEL=A6-L3-A64L32-H4D768 HPO_ROOT=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture DELETE_ORIGINALS=1
# To restore absent directories:
make evaluation-restore MODEL=A6-L3-A64L32-H4D768 HPO_ROOT=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture
```

`make evaluation-archive-dir HPO_ROOT=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture EVAL_DIR=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture/A6-L3-A64L32-H4D768/mammoth/evaluation` is the explicit-path variant, still constrained to HPO_ROOT. `make evaluation-archive-all HPO_ROOT=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture DRY_RUN=1` previews all matching directories; omit dry run only after reviewing the scope. The default is to keep originals. Existing archives are verified, not automatically refreshed; if files changed, verification may fail. Preserve old archives before arranging replacement. The implementation verifies gzip integrity and compares tar contents to the source, but this is not a substitute for a separate backup, nor a transaction across all four directories. Never run while producers can change files. Restoration skips existing directories; it does not merge partially restored trees. Inspect archive member paths before restoring an untrusted archive.

Deleting originals removes the loose plan, hypotheses, scores and configs. `make status` now reads `plan.out` from the tasks archive if the live plan is missing and looks up missing planned hypotheses and SacreBLEU results in their corresponding archives. It supports `.tar.gz`, `.tgz` and `.tar`, combines live and archived names without double-counting, and warns on unreadable archives. It opens artifact archives only when planned names are missing and does not extract files. Archive inventories are cached in disposable `*.index.json` files beside the archives; the first scan may be slow. Unchanged archives reuse cached inventories. Archived results with matching names may be counted even if stale; status does not validate their contents or freshness.

Ordinary replanning and scoring may still schedule work again because they do not consult these archives. `sacre-tsv-all` retains valid TSVs when loose scores are absent; it does not read archives. The training inspector separately reads `hypotheses.tar*` for timing; `.tgz` naming is not included in that glob. Restore before resuming or recomputing scores; do not let missing loose files masquerade as missing scientific results.

## iii. Migrate eval2 to eval3

There are two distinct migrations: directory layout and artifact names. Back up and stop jobs first. Do not run normal setup on an unmigrated tree, because it can create an `evaluation/` directory and block the directory migration.

The following uses A6-L3-A64L32-H4D768 as a concrete syntax example, not a claim that this model needs migration. It is already in the new layout in the observed LUMI session, so its migration preview should refuse. Substitute a verified legacy model before executing any migration. No confirmed unmigrated alias is available in this snapshot.

```sh
make A6-L3-A64L32-H4D768 list-eval-files
make A6-L3-A64L32-H4D768 migrate-eval-dry-run
# STOP if preview refuses or the model is already migrated.
# Only for a verified legacy model after reviewing moves:
make A6-L3-A64L32-H4D768 migrate-eval
make A6-L3-A64L32-H4D768 mk-eval3-yaml
make A6-L3-A64L32-H4D768 eval3-migrate-dry > rename-eval3.sh
# Check syntax and inspect the generated script before any execution:
bash -n rename-eval3.sh
less rename-eval3.sh
# Only after independent review and backup:
bash rename-eval3.sh
```

The first migration stages recognized legacy files, moves them into `evaluation/` and attempts rollback on failure; it refuses existing destination trees, stale staging and suspicious legacy contents/markers. It leaves training YAML and checkpoints in place. The second migration produces a combined inference YAML and a checked rename plan for canonical RFC artifact names. Its dry target can generate the YAML; it does not execute renames. `EVAL3_TASKS_FILE` can limit task IDs; `EVAL3_DEDUPLICATE_IDENTICAL=1` is an opt-in for byte-identical aliases, not general conflict resolution. `make eval3-migrate-all MIGRATE_MODELS="A6-L3-A64L32-H4D768"` pipes generated plans into Bash and actually renames files. Do not use it as a preview. Verify canonical names, accepted task list, reports location and plan afterwards; old plans may need regeneration.

## iv. Compare models.ready with actual readiness

`make inspect-ready-mismatch` shows discrepancies; `make models-ready-preview` shows proposed replacement. Choose the relevant diagnostic before `make models-ready`; both are not required. The inspector needs an existing ready file: for a genuinely new checkout without one, create an empty file only after verifying the path is absent, e.g. `test -e models.ready || touch models.ready`. A failed or empty refresh preserves the existing list. `make list` shows resolved aliases, not necessarily every line in the file. Duplicate names across roots are ambiguous (resolution prefers NMODELS); resolve collisions before evaluation. The inspector scans PMODELS, NMODELS and EXTRA_PYTORCH_ROOTS by default, not manual xtransformers collections.

## v. Add another model collection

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

For a duplicate, rename or relocate the conflicting model only after coordinating with its owner and stopping jobs. Do not resolve ambiguity by changing root order. Explicit MODELDIR does not replace a unique registered alias for continuations.

## vi. Missing train.yaml

`train.yaml` is required by normal Make setup, task selection (`inf_tasks.py`), inference YAML conversion, migration and planning dependencies. Model inspection also reads it for architecture/task metadata where available. The planner itself has a narrow fallback: if its TRAINCONFIG points to missing `train.yaml` and sibling `train-raw.yaml` exists, it uses that file. This does not bypass Make prerequisites or make the other consumers fall back. The training-status audit is log/checkpoint based, so eligibility is not proof that train.yaml exists.

Recover the authoritative config from training records or a verified archive. Compare task IDs, src_tgt, sharing groups, vocab paths and architecture to the checkpoint. If `train-raw.yaml` is verified equivalent for evaluation, arrange a documented copy or symlink to the expected name, or explicitly override TRAINCONFIG where supported. Do not overwrite a valid train.yaml or assume raw and final configs are interchangeable. An independently available `train.yamls.tgz` may be a recovery source, not proof that every model has a matching file.

## vii. Shared tokenizers and src_tgt

The current planner uses structured `src_tgt` for model vocabulary IDs. When a side is not a recognized language or localized code, it resolves the evaluation language from `mt_SRC-TGT` or `zero_SRC-TGT`, checks agreement on any unshared side, and retains the original IDs for vocabulary selection. Examples: `mt_ita-eng` / `roa-eng` evaluates Italian to English with `roa` source vocabulary; `mt_eng-ita` / `gmw-ita` evaluates English to Italian with `gmw`; `mt_kat-eng` / `ccs-eng` evaluates Georgian to English with `ccs`. The original task ID and sharing groups are retained. Same-language evaluation objectives are skipped after resolution; two distinct languages can share one vocabulary. Unresolved selected MT/zero tasks now fail before output writers open. Missing benchmark files can still reduce the plan.

For affected G32 models (for example `G2A4-L3-G32L32-H4D512`), stop old jobs, inspect existing outputs for wrong-language or wrong-snapshot provenance, then use `make G2A4-L3-G32L32-H4D512 reset-plan` followed by `make G2A4-L3-G32L32-H4D512 mk-calls`. Verify `testing.out`, expected coverage and per-task YAMLs. The fix does not automatically invalidate old hypotheses. Check `src_vocab` and `tgt_vocab` keys against the original config, and benchmark source/reference against actual languages. No full LUMI regression is claimed here.

## viii. Add testsets

There is no generic dataset plug-in registry yet. Start with a versioned benchmark and a small aligned sample. Review `downloaders/` (not included in this validation snapshot), `TRIPLES`, `TESTSET_NAMES`, `DATASET_LANGUAGE_OVERRIDES`, `dataset_ref`, `dataset_language_id`, `emit_tasks`, and proxy pairs in the planner. Define stable canonical benchmark IDs and artifact naming per RFC, locale mapping, split, reference alignment and source/reference paths. Extend migration and result readers/views if their registries require it. Add tests for missing files, locale collapse, zero-shot alignment and expected counts. Pilot one model with isolated outputs, then compare against known results. This is development work, not a current Make command. The download path has not been exercised recently; check upstream dataset changes.

## ix. Add metrics

Current SacreBLEU commands request `-m bleu chrf`; TER is off. Adding a metric requires a versioned scorer configuration, output naming/format, completion criteria, TSV parser and view support. Check `plan_eval3_inference.py`, `summarize_sacre.py`, scoring templates and the RFC. Do not assume adding `ter` to the command updates existing scores: the >500-byte completion check may skip them. Preserve old metrics and plan explicit rescoring. Verify with a small known example before bulk use.

## x. COMET

The planner writes `calls.comet.out` for complete hypotheses, but `mk-comet` only prints a not-implemented message. The separate `plan_eval3_scoring.py` has an optional COMET profile mechanism; it is not an integrated replacement for the routine Make scoring workflow. Do not interpret generated calls as completed COMET evaluation. Reinstatement needs an agreed model/version/profile, GPU environment, source/reference/hypothesis alignment, output schema, scheduling, validation and reporting. Avoid running arbitrary old calls without inspecting them and the model license. Until then, BLEU and chrF are the operational metrics.

## xi. Mixed storage devices

Normal eval3 per-model jobs use absolute paths and can operate across mounted projects/devices; the current setup separates JOBPROJECT and DISKPROJECT. Each job/container must see all required paths with appropriate permissions. Check actual device IDs with `stat -c '%d %n' /scratch/project_462001509 /scratch/project_462001087` and verify from compute nodes, not only login nodes. Local atomic replacements require the temporary file and destination to share a filesystem. The shared queue already checks queue and claims device IDs. Do not infer that arbitrary cross-device atomic renames or links work. Eval4 is planned to require a shared directory on the same device for its scheduling operations; exact scope must be agreed and tested.

## xii. Switch to eval4

Eval4 is under construction. There is no verified eval4 installation or cutover command in this archive. The intended compatibility is at the artifact level, not necessarily flags, queue entries or scripts. Finish or explicitly stop eval3 work, including continuations and experimental workers. Inventory outstanding work, checkpoint identity, accepted tasks, proxy policy, canonical artifacts and archives. Preserve validated TSVs and a backup. Establish a shared same-device scheduler directory with permissions and container visibility, agree the eval4 configuration, and pilot a single model against existing artifacts before enabling workers. Never run both schedulers on the same outputs. See [DEVELOPMENT-NOTES.md](DEVELOPMENT-NOTES.md).

## xiii. Concurrent evaluation by multiple users

Several users can operate eval3 concurrently, provided they evaluate different models. Users working with the same model directory should coordinate their activities.

Eval3 uses model-specific submission flags (`inference.submitted`, `cnt.submitted`, and `metrics.submitted`) and Slurm job-state checks to detect existing jobs. Inference also skips already existing valid hypotheses.

However, these mechanisms do not provide atomic mutual exclusion. Two users initiating evaluation of the same model simultaneously may both pass the submission checks before either records the new job ID.

To avoid conflicts:

- Coordinate ownership of models being evaluated.
- Check `make status` before submitting work.
- Remember that `make squeue` shows only your own jobs.
- Do not reset plans, force task selection, remove submission flags, or archive evaluation directories while another user is evaluating the same model.
- Coordinate cancellation and recovery of conflicting jobs before restarting evaluation.

Separate checkouts of eval3 do not provide isolation when they operate on the same model directories.

Existing hypotheses normally prevent unnecessary recomputation, but simultaneous inference on the same unfinished task is not guaranteed to be prevented.

## Additional repair notes

The current `reset-plan` recipe preserves hypotheses, scores and accepted tasks while deleting generated plans, YAMLs and `.inf` files. The earlier shell boundary and undefined `RESET_PLAN_DONE` defects have been repaired. Neither reset nor replan is transactional. Restore archives first and stop all producers before using:

```sh
make A6-L3-A64L32-H4D768 reset-replan
```

If a reset fails, inspect the actual files. With jobs stopped, `make A6-L3-A64L32-H4D768 clean-calls` followed by `make A6-L3-A64L32-H4D768 mk-calls` is a narrower way to regenerate the plan. Avoid bulk reset unless every affected model is quiescent. `mk-score-force` still has a defective recursive recipe; use explicit task acceptance and `continue-eval` instead. `status-infer` and `status-score` may plan and clear flags, and are not read-only. Do not rely on declared-only or removed targets.

`list-eval-files` expects an existing logs directory; it may print a partial report and exit nonzero when that directory is absent. Its zero-shot counts use legacy suffixes, and its TSV path can differ from `evaluation/reports/sacre.tsv`. Use `make status` and `make list-tsv-all` for the corresponding inventories.

### Recover from repeated continuation submissions

The repaired `mk-targs.mk`, force wrappers and `slurm_cnt.templ` preserve the registered model alias. Old generated scripts may contain `FIRST_GOAL=infer-score` instead of a model alias. Stop the affected jobs and dependent continuations, coordinate with other users, restore any archived inputs, and then use the following on the quiescent model:

```sh
E=/scratch/project_462001509/members/tiedeman/MARMoT/models/hpo-architecture/A6-L3-A64L32-H4D768/mammoth/evaluation
# Inspect the previous generated continuation, if present.
grep FIRST_GOAL "$E/tasks/cnt.slurm"
# Replan without deleting hypotheses or scores.
make A6-L3-A64L32-H4D768 reset-replan
wc -l "$E/tasks/plan.out" "$E/tasks/calls.out" "$E/tasks/calls.sacre.out"
# Submit the next required stage only after inspecting the plan.
make A6-L3-A64L32-H4D768 continue-eval
make squeue
```

Expect the correct alias in newly generated job names, one continuation per submitted inference or scoring job, and a dependency on that job. For the previously observed 131-hypothesis, zero-score case, the expected fresh plan is zero inference calls and 131 SacreBLEU calls, assuming all hypotheses pass the planner checks. A COMET placeholder message after scoring is normal in this version. Do not manually mark completion.

`score-if-needed` does not force fresh planning; prefer `continue-eval` when resuming. `infer-score` and direct scoring targets should only be used with fresh nonempty corresponding call lists. The current lock checks are not atomic and some treat a failed Slurm query as absence of a job; independently verify scheduler availability and ownership before repairs.


If a command fails, inspect `evaluation/testing.err`, Slurm stderr/stdout and flags; verify paths, backend, accepted tasks and dataset files. Do not remove flags blindly: a missing flag is not proof that no job is running. If a plan unexpectedly contains only a few tests, diagnose task resolution, proxy policy and data availability before submitting more jobs.

See [VALIDATION.md](VALIDATION.md) for source checks, isolated tests and the LUMI acceptance procedure.
