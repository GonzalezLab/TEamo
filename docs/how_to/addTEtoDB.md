
TEamo takes as reference TE database a file named `allDatabases.clustered_rename.fa`
that is present in the MCHelper database folder (MCHelper/db/) or a file with the
same name but located under `data/db/` directory. For instance, if a user wants
to include the consensus sequences that are present in a given file (e.g. `external_TEs.fa`)
, it is done by executing:

```bash
cat MCHelper/db/allDatabases.clustered_rename.fa external_TEs.fa > data/db/allDatabases.clustered_rename.fa
```
It is recommended to execute some sanity checks to this new database: 1) rename duplicate IDs if present, and 2) create the blast database.

```bash
python3 scripts/curation_toolkit.py rename_duplicates data/db/allDatabases.clustered_rename.fa data/db/allDatabases.clustered_rename.fa
makeblastdb -in data/db/allDatabases.clustered_rename.fa -dbtype nucl
```
