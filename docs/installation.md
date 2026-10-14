## Installation

### Docker

### From source

#### Windows

TEamo was originally developed on Linux, as it is intended to be executed on servers or workstations with relatively high capacities. The app is a Shiny app written in R, so potentially it can be executed from an R installation on Windows with conda. However, some dependencies like bedtools do not work on Windows, so it will fail.

Nevertheless, it can be executed within the Windows Subsystem for Linux (WSL). You might want to install it following [official instructions](https://learn.microsoft.com/en-us/windows/wsl/install). We have recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with Windows installation.

Once in the WSL, proceed with the [Linux instructions](#linux).

#### Linux

TEamo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

**0. Prerequisites:** Install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour. We encourage installing miniforge3, but any conda or miniconda should work.

**1. Clone the repository with the submodules**

```bash
git clone --recurse-submodules git@github.com:AdriTara/TEamo.git
```

**2. Create conda environment for TEamo**

```bash
cd TEamo
conda env create -f TEamo.yml
conda activate TEamo
```

**3. Install Heliano**

```bash
cd heliano && bash configure.sh
```
