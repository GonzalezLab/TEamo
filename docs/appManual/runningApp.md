# Run
## Docker

The docker image contains everything needed to perform the manual curation. The
container exposes the port 3001 to access it via web browser. In addition,
users might want to bind a persistent data volume.

```bash
docker run -d --name teamo \
  -p host_port:3001 \
  -v host_path:/data \
  atsanchez/teamo:latest
```

## From source

The recommended way to start TEamo is with the provided startup script, which
launches both the Shiny backend and the Node proxy server:

```bash
cd TEamo
conda activate TEamo
bash run_app.sh
```

Once running, open a browser and navigate to `http://localhost:3001`
(or `http://<server-IP>:3001` for remote installations), showing the app layout:

The app layout relies on a master table to select the data. When the app has no
data (image below), the master table will show a message.

![](appManual/imgs/teamo_layout.png)


<details>
<summary><h2>## Running with credentials (demo mode)</h2></summary>

Although it was designed for single users, a login gate was created for demo instances or
for execution in environments with more than one user. When executing the app, any
user with access to the computer or to the network may access to the running instance.
The the login gate can be enabled by passing a credentials file:

```bash
bash run_app.sh --credentials credentials.tsv
docker run atsanchez/teamo:latest --credentials credentials.tsv
```

Credentials are stored in a TSV file:

| username | password |
| ----- | ----- |
| demo | 2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea |

The `password` column stores a SHA-256 hash of the plain-text password. Generate one with:

```bash
echo -n "yourpassword" | sha256sum
```

or in R:

```r
digest::digest("yourpassword", algo = "sha256", serialize = FALSE)
```

!!! warning
    Replace the default credentials before sharing a demo instance. The repository ships with a default `demo`:`demo` account.
    
</summary>

This section provides an overview of TEamo's main functionalities and guides you
through the process of transposable element (TE) discovery, inspection, annotation, and curation.

- [**TE discovery:**](teDiscovery.md) Explore candidate transposable elements identified by computational tools.
- [**TE curation:**](pipelineHelp.md) Inspect candidates, review evidence from different pipelines, and manually curate TE annotations.
- [**TE annotation:**](teAnnotation.md) Review and manage the resulting TE annotations.

Select a subsection to learn more about each functionality and how to use it.