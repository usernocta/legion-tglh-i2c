# Publish this project to GitHub

The repository is prepared for GitHub. To create it under your own GitHub account and publish the first source-only release:

1. Install Git and GitHub CLI (`gh`).
2. Authenticate once: `gh auth login`.
3. Open Terminal in this project folder.
4. Run:

   ```sh
   ./scripts/publish_github.sh
   ```

By default this creates the **public** repository `legion-tglh-i2c`, pushes the `main` branch, creates tag `v0.1.0`, and publishes a GitHub Release with a source archive attached.

To choose a different repository name or make it private:

```sh
GITHUB_REPO_NAME=my-legion-touchpad GITHUB_REPO_VISIBILITY=private ./scripts/publish_github.sh
```

The script refuses to overwrite an existing Git repository remote or release tag. Review the visibility setting before running it. The release is explicitly a **source/build-enablement** release: no compiled `.kext` or claim of working touchpad hardware is included.
