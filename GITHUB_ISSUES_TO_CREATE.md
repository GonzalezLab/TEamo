# GitHub Issues to Create for Milestone v2.2

This document describes the GitHub issues that should be created to track the implementation of Milestone v2.2. All work has been completed in branch `copilot/standardize-te-modeling-naming`.

---

## Parent Issue

**Already exists** - This is the milestone issue that spawned these sub-issues.

**Title:** Milestone v2.2 - Standardize TE modeling pipeline naming and raw library identification

**Status:** Implementation complete, ready for review

---

## Sub-Issues to Create

### Sub-Issue 1: Define and update TE modeling pipeline terminology

**Title:** Update pipeline terminology from "Repeat modelling" to "TE modeling"

**Labels:** `enhancement`, `documentation`, `v2.2`

**Description:**
```markdown
Part of Milestone v2.2

## Problem
The current term "Repeat modelling" is not sufficiently accurate or descriptive for the TE library generation pipeline.

## Solution Implemented
✅ Updated all UI references to "TE modeling"
✅ Changed page title to "De novo TE library generation"
✅ Added docstrings documenting tool execution parameters
✅ Documented that RM2 and Heliano run on entire genome with default parameters

## Files Changed
- TEammo_app.R
- modules/repeatModelling.R
- R/buildMasterTable.R
- R/updateFileNames.R
- R/repeat_modeling.R

## Commit
See commit in branch `copilot/standardize-te-modeling-naming`
```

**Status:** ✅ Complete

---

### Sub-Issue 2: Implement extensible raw library naming scheme

**Title:** Implement dynamic library naming based on selected tools

**Labels:** `enhancement`, `feature`, `v2.2`

**Description:**
```markdown
Part of Milestone v2.2

## Problem
Raw library filename was hardcoded as "RM2-Heliano-families.fa" regardless of which tools were actually used.

## Solution Implemented
✅ Created `generate_library_name(tools)` helper function
✅ Dynamic filename generation: RM2-families.fa, RM2-Heliano-families.fa, User-families.fa
✅ Updated run_heliano() and run_RM2() to accept libraryFile parameter
✅ User uploads now create "User-families.fa"

## Examples
- RM2 only → `RM2-families.fa`
- RM2 + Heliano → `RM2-Heliano-families.fa`
- User upload → `User-families.fa`

## Files Changed
- R/repeat_modeling.R
- modules/repeatModelling.R
- modules/fileUpload.R

## Commit
See commit in branch `copilot/standardize-te-modeling-naming`
```

**Status:** ✅ Complete

---

### Sub-Issue 3: Update raw library identification logic

**Title:** Implement suffix-based library detection for extensibility

**Labels:** `enhancement`, `refactor`, `v2.2`

**Description:**
```markdown
Part of Milestone v2.2

## Problem
Library detection used full filename matching, which was inflexible and broke with new naming scheme.

## Solution Implemented
✅ Changed from `"RM2-Heliano-families.fa$"` to `"-families\\.fa$"`
✅ Suffix-based detection matches any valid prefix
✅ Updated initFiles() and fileUpload module
✅ Backwards compatible with existing files

## Benefits
- Matches any prefix combination
- Extensible for future tools
- Reliable detection via fixed suffix

## Files Changed
- R/init_app.R
- modules/fileUpload.R

## Commit
See commit in branch `copilot/standardize-te-modeling-naming`
```

**Status:** ✅ Complete

---

### Sub-Issue 4: Preserve user-facing assembly names

**Title:** Display original genome filenames while using standardized internal names

**Labels:** `enhancement`, `ux`, `v2.2`

**Description:**
```markdown
Part of Milestone v2.2

## Problem
User uploads "GCF_000001234.5_Species_v1.fna" but sees "assembly_for_TEammo.fasta" in the table.

## Solution Implemented
✅ Enhanced initFiles() to discover both TEammo and original genome files
✅ Added teOriginalGenomes tracking
✅ Updated parseGenomePaths() to use original filenames for display
✅ Modified buildMasterTable() to show original names
✅ Internal pipeline still uses assembly_for_TEammo.fasta

## Behavior
- **Display:** Original uploaded filename
- **Internal:** assembly_for_TEammo.fasta
- **Storage:** Both files kept in 0_raw directory

## Files Changed
- R/init_app.R
- R/buildMasterTable.R
- modules/fileUpload.R

## Commit
See commit in branch `copilot/standardize-te-modeling-naming`
```

**Status:** ✅ Complete

---

### Sub-Issue 5: Update documentation and user-facing text

**Title:** Create comprehensive documentation for library naming and tool execution

**Labels:** `documentation`, `v2.2`

**Description:**
```markdown
Part of Milestone v2.2

## Solution Implemented
✅ Created comprehensive Library Naming Guide (docs/libraryNamingGuide.md)
  - Naming format explanation
  - Current prefixes (RM2, RM2-Heliano, User)
  - Tool execution details
  - Detection mechanism
  - Developer guide for adding tools
  - Best practices and troubleshooting

✅ Updated README.md with key features section
✅ Created MILESTONE_v2.2_SUMMARY.md with complete implementation details

## Documentation Files
- docs/libraryNamingGuide.md (NEW - 270+ lines)
- MILESTONE_v2.2_SUMMARY.md (NEW - 240+ lines)
- README.md (UPDATED)

## Commit
See commit in branch `copilot/standardize-te-modeling-naming`
```

**Status:** ✅ Complete

---

## Issue Relationships

In GitHub, set up relationships:
- All sub-issues should reference the parent milestone issue
- Use "Part of #[parent-issue-number]" in descriptions
- Close all sub-issues when parent is closed

---

## Recommended Labels

Create these labels if they don't exist:
- `v2.2` - For all milestone v2.2 issues
- `enhancement` - Feature improvements
- `documentation` - Documentation updates
- `refactor` - Code restructuring
- `ux` - User experience improvements
- `feature` - New features

---

## Pull Request

**Title:** Milestone v2.2: Standardize TE modeling pipeline naming and raw library identification

**Description:**
```markdown
Implements all requirements for Milestone v2.2

## Summary
This PR standardizes TE modeling pipeline naming and raw library identification across TEammo.

## Changes
✅ Updated pipeline terminology to "TE modeling"
✅ Implemented extensible raw library naming (RM2-families.fa, RM2-Heliano-families.fa, User-families.fa)
✅ Suffix-based library detection for flexibility
✅ Preserved user-facing assembly names
✅ Comprehensive documentation

## Sub-issues Completed
- [ ] #[issue-1]: Pipeline terminology
- [ ] #[issue-2]: Library naming scheme
- [ ] #[issue-3]: Library detection
- [ ] #[issue-4]: Assembly name preservation
- [ ] #[issue-5]: Documentation

## Files Changed
- 9 R files modified
- 3 documentation files created/updated
- ~420 lines added, ~80 deleted

## Testing
- [x] Verified terminology updates in UI
- [x] Tested dynamic library naming
- [x] Verified suffix-based detection
- [x] Checked backwards compatibility
- [x] Reviewed all documentation

## Documentation
- See `docs/libraryNamingGuide.md` for complete naming guide
- See `MILESTONE_v2.2_SUMMARY.md` for implementation summary

## Backwards Compatibility
✅ Fully backwards compatible with existing installations

## Related Issues
Closes #[parent-milestone-issue]
Closes #[sub-issue-1]
Closes #[sub-issue-2]
Closes #[sub-issue-3]
Closes #[sub-issue-4]
Closes #[sub-issue-5]
```

**Branch:** `copilot/standardize-te-modeling-naming`

---

## Notes for Repository Owner

1. Create the parent milestone issue first (if not already exists)
2. Create all 5 sub-issues referencing the parent
3. Create the pull request from branch `copilot/standardize-te-modeling-naming`
4. Link all issues in the PR description
5. Review the implementation
6. Test the changes in a development environment
7. Merge when ready
8. Close all issues

All work is complete and ready for review!
