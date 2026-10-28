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

<details markdown="1">
<summary><h2>Running with credentials (demo mode)</h2></summary>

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
    
</details>

## Basic layout

Once the app is running, it is served through the port 3001. If you installed it in a local computer,
you will need to access to http://localhost:3001 (or `http://<server-IP>:3001` for remote installations),
and the empty app layout is a dashboard with 3 main parts (see screenshot below):

- App header (A): it is a horizontal yellow/orange space that hosts the app name and a hamburger (three horizontal lines) menu button (A.1).

- On the left there is a sidebar with different app tabs (B). This sidebar allows
you to navigate between the different app modules, and can be hidden by pressing
the menu button (A. 1). It also includes a menu to increase the text size and a
button to load the toy datasets (See Description of toy datasets for further information on the content).

- On the right there is the main body of the app (C), which displays the contents of the app.


![TEamo general layout](imgs/TEamo_general-layout.png)


Then, you are ready to run the different tools included in the app:

- [**TE discovery:**](teDiscovery.md) Needs a genome assembly as input and executes TE discovery tools to create a raw library.
- [**TE curation:**](pipelineHelp.md) Needs a genome assembly and a raw library to perform manual curation of the TE candidates.
- [**TE annotation:**](teAnnotation.md) Annotates the curated TEs in a genome and allows to visualize them in a genome browser.
