# TEamo

TEamo: the final toolkit for genome-wide transposable element annotation

## Citation


## Useful content

- [Installation instructions:](docs/installation.md). Read its dedicated section in the documentation.
- [Running the App](docs/runningApp.md)
- [Nextflow module](docs/how_to/runNextflow.md).
- [Known bugs](https://github.com/GonzalezLab/TEamo/issues). Found a bug? Please report it as an issue
in this repository. Please read the How To's section before asking for help, it might have been already adressed!

# Contributing

## Branching Strategy

This repository follows a branch-based development workflow with three main branches:

- **`main`**: Production-ready code. Updates are only allowed through pull requests from `test`.
- **`test`**: Integration and testing branch. Updates are allowed through pull requests from `dev`.
- **`dev`**: Main development branch. Accepts direct pushes from the repository
maintainer (@adritara) and pull requests from feature or implementation-specific branches.

Additional branches are created for individual features or implementations.
Once development is complete, these branches are merged into `dev` through pull requests.
Changes are then promoted from `dev` to `test` for validation and, once approved, from `test` to `main` for production deployment.

This workflow separates ongoing development, testing, and production releases while keeping changes traceable through pull requests.
