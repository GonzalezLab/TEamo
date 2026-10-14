## Running the App

The recommended way to start TEamo is with the provided startup script, which launches both the Shiny backend and the Node proxy server:

```bash
cd TEamo
conda activate TEamo
bash run_app.sh
```

Once running, open a browser and navigate to `http://localhost:3001` (or `http://<server-IP>:3001` for remote installations).

To run directly with R (without the Node proxy):

```bash
Rscript TEamo_app.R
```

This serves the app on `http://0.0.0.0:3001`.

### Running with credentials (demo mode)

To enable the login gate, pass a credentials file:

```bash
bash run_app.sh --credentials credentials.tsv
```

Credentials are stored in a TSV file:

```
username	password
demo2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea
```

The `password` column stores a SHA-256 hash of the plain-text password. Generate one with:

```bash
echo -n "yourpassword" | sha256sum
```

or in R:

```r
digest::digest("yourpassword", algo = "sha256", serialize = FALSE)
```

!!! warning
    Replace the default credentials before sharing a demo instance. The repository ships with a default `demo`/`demo` account.
