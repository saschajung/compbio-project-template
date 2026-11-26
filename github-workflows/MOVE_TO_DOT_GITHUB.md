# Move these workflow files

The two workflows belong in `.github/workflows/`, which could not be written
directly. From the repository root, run once:

    mkdir -p .github/workflows && mv github-workflows/*.yml .github/workflows/

then delete this folder.
