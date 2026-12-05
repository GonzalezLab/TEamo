# Share your data with the developers

This folder is used to share TEamo data with the developers so that we can
reproduce a problem with your own assembly (a "reproducible example", although
not a minimal one). Please read these instructions before uploading anything.

The upload link is <https://saco.csic.es/s/Brqr2rsyXxy6m4c>. It is
**upload-only**: you cannot see what other users uploaded, and your files are
only visible to the TEamo developers. Put your files inside a folder as
described below.

## 1. Create a folder named `YYYYMMDD_username`

- `YYYYMMDD`: the upload date (e.g. `20261130`).
- `username`: your GitHub username, so that we can link the data to your
  GitHub issue.

```bash
mkdir 20261130_username
```

## 2. Compress your data with `tar`

From the TEamo folder, compress the folder of the assembly (species/strain)
that shows the problem:

```bash
tar -zcvf data.tar.gz data/spp/strain
```

Replace `spp/strain` with your species and strain folders (e.g.
`data/Drosophila_melanogaster/ISO1`).

## 3. Compute the checksum

The checksum lets us check that the file was not corrupted during the upload.
Use SHA-256 (preferred) or MD5:

```bash
sha256sum data.tar.gz > data.tar.gz.sha256   # Linux
shasum -a 256 data.tar.gz > data.tar.gz.sha256   # macOS
```

```bash
md5sum data.tar.gz > data.tar.gz.md5   # Linux
md5 -r data.tar.gz > data.tar.gz.md5   # macOS
```

## 4. Upload the folder

Move both files into your folder:

```text
20261130_username/
├── data.tar.gz
└── data.tar.gz.sha256   (or data.tar.gz.md5)
```

```bash
mv data.tar.gz data.tar.gz.sha256 20261130_username/
```

Upload the whole `20261130_username` folder through the link above. Then
mention the folder name in your
[GitHub issue](https://github.com/GonzalezLab/TEamo/issues) so we know which
data belongs to it.

!!! note
    Only upload data you are allowed to share with the TEamo developers.
