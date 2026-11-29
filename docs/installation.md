# Installation

---

**Requisites**

The app itself is lightweight and cross platform and has been tested to work in 
the main operating systems (Linux, Windows and MacOS). The minimum requirements
are to have R and the packages in the r-requirements file.

However, it is intended to be executed on servers or workstations with relatively high capacities,
as it is heavily dependent on external tools and can be applied to all
eukaryotic genomes, so it is difficult to set the exact minimum hardware requirements. 
Indeed some dependencies (like bedtools) are not natively available for Windows and therefore can’t be executed. 
Windows users are encouraged to use the [Windows Subsystem for Linux (WSL)](https://learn.microsoft.com/en-us/windows/wsl/install)
or the docker images. We recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with Windows installation.

---

## Docker

This is the easiest and safest installation mode. We provide a containerized image
that is available in the [dockerhub repository](https://hub.docker.com/repository/docker/atsanchez/teamo/general). 
The image is ~20 GB size and is pulled by executing:

```bash
docker pull atsanchez/teamo:latest
```

## From source

TEamo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

**0. Prerequisites:** Install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour.
We encourage installing miniforge3, but any conda or miniconda should work.

!!! warning
    Users have reported problems related to errors with the “defaults” channel enabled
    from Anaconda (due to policy and commercial terms of use). Please ask your IT how to manage a solution or use a docker image.

**1. Clone the repository with the submodules**

```bash
git clone --recurse-submodules git@github.com:AdriTara/TEamo.git
```

**2. Execute configuration script**. This might take a while, as the script will
install miniforge (if no conda installation), create the `TEamo` conda environment,
configure Heliano and TE-Aid, and prepare all databases needed by MCHelper.
This minimal installation is enough to run every module of the app
(TE discovery, TE curation and TE annotation).

```bash
cd TEamo
bash configure.sh
```

**3. (Optional) Configure the Nextflow pipeline.** The [Nextflow module](how_to/runNextflow.md)
for batch processing additionally uses HiTE, which needs its own conda environment.
It is not installed by default; enable it with:

```bash
bash configure.sh --nextflow
```
