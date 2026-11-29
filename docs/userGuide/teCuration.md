# TE curation overview

The **TE curation** section is the core of TEamo. It turns a raw TE library
(the output of _de novo_ TE discovery tools or a library provided by the user)
into a curated, non-redundant and classified TE library. Curation is a
multi-step process: an automatic curation with
[MCHelper](https://github.com/GonzalezLab/MCHelper) followed by several manual
curation (MC) steps, in which the curator inspects each consensus sequence with
the help of [TE+Aid](https://github.com/clemgoub/TE-Aid) plots and a multiple
sequence alignment (MSA) of its genomic copies.

When _de novo_ TE discovery finishes, the raw library is created with the suffix
`-rawLib.fa`, prefixed with the tools that were run (e.g. `RM2-Heliano-rawLib.fa`
when RM2 and Heliano were run, `RM2-rawLib.fa` if only RM2 was run).

<!-- TODO: GIF uploading data and selecting an assembly to curate -->

The body of the section is divided into five tabs:

| Tab | Purpose | Help |
|-----|---------|------|
| **Select data** | Choose the assembly to curate, or upload a genome and a raw library | This page |
| **1st MC** | Automatic curation (MCHelper) + manual inspection of the **complete** models | [Automatic pipelines](pipelineHelp.md) |
| **2nd MC** | 80-80-80 homology search; manual inspection of complete models **without** a known family | [Automatic pipelines](pipelineHelp.md) |
| **3rd MC** | Optional: 80-80-80 homology search and manual inspection of **incomplete** models | [Automatic pipelines](pipelineHelp.md) |
| **Finalize curation** | Join, de-duplicate and review the final library; name new families | [Finalize curation](finalCurationHelp.md) |

The manual inspection panel shared by all MC steps is described in
[Manual inspection](manualInspectionHelp.md).

!!! info "Long processes run in the background"
    The automatic steps (TE discovery and every **Run pipeline** button) are
    executed in the background. While they run you can keep using the app, for
    instance to run the automatic curation of one assembly while manually
    curating another one.

---

## Select data

This tab shows the **master table** with every assembly available under
`data/<species>/<strain>/` and its progress. When there are no assemblies the
table shows a message instead.

Clicking the play button of a row selects that assembly and takes you
directly to the curation tab that corresponds to its current progress (e.g. an
assembly in `To curate` opens the **1st MC** tab).

### Progress column

The progress of each assembly is derived from the files present on disk, so it
is preserved when the app is restarted:

| Progress | Meaning |
|----------|---------|
| `No raw library` | Genome uploaded, no raw TE library yet (run [TE discovery](teDiscovery.md) or upload a library) |
| `Running TE discovery` | RepeatModeler2 (and optionally Heliano) is running |
| `To curate` | Raw library ready; curation can start in **1st MC** |
| `Running automatic curation` | MCHelper is running |
| `1st manual curation` | Manual inspection of complete models |
| `2nd manual curation` | Manual inspection of complete models without 80-80-80 hit |
| `Incomplete library step` | 3rd MC (incomplete models) pending or in progress |
| `To create final library` | Ready to run the **Finalize curation** pipeline |
| `To review final library` | Final library built, pending final review / **Finish curation** |
| `Curation complete` | Curated library generated; annotation can start |
| `Annotation done` | [TE annotation](teAnnotation.md) finished |

### Upload a raw TE library

If you already have a raw TE library (for example from another discovery tool,
or because TEamo was installed in *curator* mode without the TE discovery
module), you can start the curation directly:

1. Use the two **Browse** buttons to select the **genome file** and the
   **raw lib file**.
2. Enter a **species** and a **strain** name.
3. Click **Upload data**.

The library file name is free: TEamo stores it as
`data/<species>/<strain>/RM2_output/User-rawLib.fa` and the assembly appears in
the master table with the progress `To curate`.

!!! warning "Library requirements"
    - Sequence IDs must follow the RepeatMasker format `name#classification`
      (e.g. `rnd-1_family-12#LTR/Gypsy`, or `#Unknown` when unclassified).
    - Sequence IDs must be unique.
    - New families are only named automatically at the end of the curation
      if their IDs start with `rnd-`, `ltr-`, `HLE1_` or `HLE2_` (see
      [Finalize curation](finalCurationHelp.md#finishing-the-curation-and-naming-new-families)).

    The upload is rejected otherwise.

!!! info "Genome processing"
    The genome may be compressed (gzip, bzip or zip). TEamo writes a copy named
    `data/<species>/<strain>/0_raw/assembly_for_TEamo.fasta` in which sequence
    headers only contain alphanumeric characters, `_` and `-` (any other
    character is replaced by `_`) and are truncated to 20 characters, as
    required by RepeatMasker. Characters other than letters, digits and `.` in
    the species and strain names are replaced by `.`.
