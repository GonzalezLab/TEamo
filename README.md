# TEamo

TEamo is a user-friendly app for transposable element discovery, curation, and
annotation across eukaryotic species. The main feature of TEamo is a manual curation module that allows users to correct errors in TE libraries, including removing false positives, re-classifying TEs, and correcting TE boundaries. In addition, TEamo offers interactive modules for generating de novo TE libraries, and for TE annotation post-curation.  Learning how to use TEamo is aided by a detailed online documentation, training TE libraries, and a comprehensive guideline aimed at teaching non-experts the key properties for TE curation.


## Citation

Tarazona-Sánchez, A., McKeown, D., Flames, N., González, J.  **TEamo: a user-friendly app for transposable element discovery,
curation, and annotation across eukaryotic species.** (In preparation).

## Useful content

- [Installation](https://gonzalezlab.github.io/TEamo/installation/)

  - Docker: For a quick and easy installation we encourage to use the testing docker image `docker pull atsanchez/teamo:test`, and run it with `docker run -p 3001:3001 atsanchez/teamo:test`.

- [User's guide](https://gonzalezlab.github.io/TEamo/userGuide/runningApp/)
- [How to's](https://gonzalezlab.github.io/TEamo/how_to/overview/)
- [Toy datasets](https://gonzalezlab.github.io/TEamo/toyData/): input example files for the app.
- [Walk through video](https://vimeo.com/1256147697). A step-by-step guide that shows users how to navigate TEamo.
- [Known bugs](https://github.com/GonzalezLab/TEamo/issues). Found a bug? Please report it as an issue
in this repository. Please read the How To's section before asking for help, it might have been already addressed!

Please visit the online [documentation](https://gonzalezlab.github.io/TEamo/) available in github pages.

# Contributing

## Pull Request and Merge Procedure

The following procedure must be followed when submitting and merging pull requests:

1. **Feature development:** Contributors create a dedicated branch from `dev` for each feature or implementation. Once the work is complete, they open a pull request targeting `dev`. The maintainer reviews and approves the changes before merging.

2. **Development to testing:** When a set of changes is ready for validation, the maintainer opens a pull request from `dev` to `test`. After review and successful validation, the pull request is merged into `test`.

3. **Testing to production:** Once the changes in `test` have been validated and are ready for release, the maintainer opens a pull request from `test` to `main`. After approval, the pull request is merged into `main`.

4. **Merge strategy:** Pull requests between the permanent branches (`dev`, `test`, and `main`) should use **Create a merge commit** to preserve the original commit history and maintain the ancestry relationship between branches. Pull requests from feature branches into `dev` may use **Squash and merge** to keep the development history concise.

5. **Branch synchronization:** After merging changes into `main`, synchronize `dev` with `main` when necessary to incorporate release-related merge commits and keep the development branch up to date. This can be done by merging `main` into `dev`, resolving any conflicts, and pushing the updated branch. Alternatively, this synchronization can be performed through a pull request from `main` to `dev`.

6. **Issue tracking:** Pull requests and commits should reference the relevant GitHub issues whenever applicable. Issues should be closed only after confirming that the corresponding changes have been merged into the appropriate branch.

This procedure preserves the separation between development, testing, and production while maintaining a traceable commit history and ensuring that changes are properly reviewed before release.
