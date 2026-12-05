# Troubleshooting

Known issues found when installing or running TEamo, and how to solve them.

## `Illegal instruction (core dumped)` when importing polars

**Symptom.** A Python step (e.g. MCHelper) crashes with:

```
Illegal instruction (core dumped)
```

You can confirm that `polars` is the culprit with:

```bash
conda run -n TEamo python -c "import polars"
```

**Cause.** The default `polars` build is compiled with modern CPU instruction
sets (AVX2, FMA, BMI...). Older processors that lack them, such as the
Intel Core i7-3770 (Ivy Bridge, x86_64), abort as soon as the library is
loaded. You can check which flags your CPU supports with
`grep -o -w 'avx2\|fma\|bmi2' /proc/cpuinfo | sort -u` (no output for `avx2`
means your CPU is affected).

**Solution.** Replace the conda `polars` package with the runtime-compatible
build from PyPI, which does not require those instructions:

```bash
conda activate TEamo
conda remove --force polars        # or: mamba remove --force polars
pip install "polars[rtcompat]"
python -c "import polars; print(polars.__version__)"
```

!!! note
    Running `bash configure.sh` again (or `conda env update` with any of the
    layer files) may reinstall the conda `polars` package. If the error comes
    back, repeat the steps above.
