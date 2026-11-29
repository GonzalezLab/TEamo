# TEamo

**TEamo** is a web application for the inspection, annotation, and
manual curation of transposable elements (TEs). It brings together
results from multiple TE identification and characterization tools in
one interface, helping researchers review candidate elements, compare
supporting evidence, and record curation decisions.

## What can you do with TEamo?

-   **Inspect candidate transposable elements** and review the evidence
    available for each candidate.
-   **Bring together results from different tools**, including
    RepeatModeler2, HELIANO, MCHelper, RepeatMasker and OneCodeToFindThemAll.
-   **Explore visual evidence**, including TE-Aid plots, to support the
    assessment of candidate elements.
-   **Curate annotations manually** using the application's inspection
    and curation interface.
-   **Record curation progress** and keep track of decisions made during
    the review process.

## How does the workflow work?

TEamo is organised in three modules (sidebar sections):

- **[TE discovery](appManual/teDiscovery.md)** (A): generates a raw library of
  repetitive elements from a genome assembly with _de novo_ TE discovery tools
  (RepeatModeler2 and HELIANO from the app; HiTE is also available in the
  [Nextflow pipeline](how_to/runNextflow.md)).
- **[TE curation](appManual/teCuration.md)** (B): curates the raw library with
  MCHelper and TE+Aid. It consists of an automatic curation with MCHelper followed
  by manual curation steps, and produces a curated TE library.
- **[TE annotation](appManual/teAnnotation.md)** (C): annotates the TEs in the
  genome assembly with RepeatMasker and OneCodeToFindThemAll, and shows them in
  an interactive genome browser (JBrowse2).

Each module can also start from external inputs: a raw library can be uploaded
to skip TE discovery.

![Flow chart of the TEamo workflow](imgs/teamo_workflow.png)

The time-consuming pipelines (TE discovery tools and the **Run pipeline** buttons
of the curation steps) run in the background, so you can keep using the app
meanwhile, e.g. running the automatic curation of one genome assembly while
manually curating another one.

A typical TEamo workflow consists of the following steps:

1.  **Prepare the input data.** Upload a genome assembly, preferrably generated 
    with long reads. Users can also upload a raw TE library.
2.  **Load and inspect candidates.** Run the automatic pipelines (either generate
    the raw library or perform an initial automatic curation).
3.  **Review the evidence.** Compare tool outputs and visualisations to
    assess the structure and classification of each candidate.
4.  **Curate the annotation.** Record the appropriate decision and any
    relevant notes using the available curation controls.
5.  **Review the results.** Check the curated records and save or export
    the results.

## Getting started

If you are new to TEamo, we recommend following this order:

1.  **[Installation](installation.md)** --- install and launch TEamo.
2.  **[User guide](appManual/overview.md)** --- learn how to navigate the
    interface and inspect candidates. The app manual itself covers the main
    curation workflow.
3.  **[How To's and FAQ](how_to/overview.md)** --- find solutions to
    common issues.
4.  **[Toy datasets](toyData.md)** --- practise with the datasets included in
    TEamo.

## Who is TEamo for?

TEamo is intended for researchers working on transposable-element
annotation who need to inspect computational predictions and combine
evidence from multiple tools with expert manual review.

## About this documentation

This documentation covers the installation and use of TEamo, explains
the main curation workflow, and provides guidance for interpreting the
information displayed by the application. Use the help buttons inside
TEamo for context-sensitive explanations of individual interface
elements.

---

## Citation

Tarazona-Sánchez, A., McKeown, D., Flames, N., González, J.  **TEamo: a user-friendly app for transposable element discovery,
curation, and annotation across eukaryotic species.** (In preparation).

See also the [references](references.md) of the tools integrated in TEamo.
