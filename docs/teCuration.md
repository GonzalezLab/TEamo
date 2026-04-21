
# Manual Curation Workflow

Once RepeatFinder tools have finished, the app guides you through a structured manual curation pipeline:

1. **Automatic Curation** — MCHelper automated mode + first manual inspection (trim and validate TE models).
2. **Complete Models** — Assign complete TE models to families (80-80-80 rule); inspect borderline sequences.
3. **Standby Library** — Automated recovery using a permissive 70-70-70 BLASTn and cross_match validation.
4. **Incomplete Models** — Recover solo LTRs, MITEs, Mavericks, and other atypical TEs.
5. **Final Library** — Unify, remove redundancy with CD-HIT, final manual check, and name new families.

See the [online documentation](https://adriTara.github.io/TEamo/) for detailed guidance on each step.
