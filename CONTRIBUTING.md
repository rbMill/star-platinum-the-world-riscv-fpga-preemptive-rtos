# How we work in this repository

`main` holds only work that has been checked. Nobody commits to it directly.

## Making a change

1. Update your copy of `main`.
2. Create a branch named after the work, for example `timer/connect-clint` or `docs/memory-map`.
3. Make small commits. Each one should do one thing.
4. Push the branch and open a pull request.
5. A teammate reviews it. Merge only after the test evidence is linked.

## Commit messages

Start with the area, then say what changes: `area: do something`

- `timer: connect mtip_o to timer_intr`
- `kernel: add process table`
- `docs: add memory map`
- `baseline: clear MTIP when the timer output is low`

Always use `baseline:` when changing inherited code, so that our changes are easy to list at the defense.

New hardware goes in `rtl/`. Changes to the inherited processor are made in place in `src/`. Never move or rename inherited files, because that makes our changes hard to see. Never move the `baseline-v0` tag.

## Results

Save evidence in `results/YYYY-MM-DD_test_name/` with the log and a short README: what was tested, the commit, the tool version and the result. Save failures too.

## Never commit

Passwords, tokens, personal data, student records, Vivado output folders or bitstreams.
