#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REPO_NAME="${GITHUB_REPO_NAME:-legion-tglh-i2c}"
VISIBILITY="${GITHUB_REPO_VISIBILITY:-public}"
VERSION="${GITHUB_RELEASE_VERSION:-v0.1.0}"

case "$VISIBILITY" in
  public|private|internal) ;;
  *) echo "GITHUB_REPO_VISIBILITY must be public, private, or internal." >&2; exit 2 ;;
esac

for tool in git gh python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Missing required command: $tool" >&2; exit 2; }
done

gh auth status >/dev/null

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git init -b main
else
  echo "Using existing Git worktree: $ROOT"
fi

if git remote get-url origin >/dev/null 2>&1; then
  echo "An origin remote already exists. Refusing to guess which GitHub repository to publish to." >&2
  echo "Review/remove the remote manually, then rerun this script." >&2
  exit 3
fi

if ! git var GIT_AUTHOR_IDENT >/dev/null 2>&1; then
  echo "Configure your Git author first: git config --global user.name / user.email" >&2
  exit 2
fi

# Run the package's local, hardware-independent checks before publishing.
python3 -m unittest discover -s tests -v
bash -n scripts/prepare_upstream.sh scripts/build_release.sh scripts/publish_github.sh

if git rev-parse --verify HEAD >/dev/null 2>&1; then
  git add -A
  if ! git diff --cached --quiet; then
    git commit -m "Prepare Lenovo Tiger Lake-H I2C enablement package"
  fi
else
  git add -A
  git commit -m "Initial Lenovo Tiger Lake-H I2C enablement package"
fi

git branch -M main

gh repo create "$REPO_NAME" "--$VISIBILITY" --source="$ROOT" --remote=origin --push

FULL_NAME="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
echo "Created and pushed https://github.com/$FULL_NAME"

if git rev-parse -q --verify "refs/tags/$VERSION" >/dev/null; then
  echo "Tag $VERSION already exists locally; refusing to replace it." >&2
  exit 4
fi

git tag -a "$VERSION" -m "Release $VERSION — source/build-enablement package"
git push origin "$VERSION"

mkdir -p dist
ASSET="${REPO_NAME}-${VERSION}-source.zip"
git archive --format=zip --prefix="${REPO_NAME}-${VERSION}/" -o "dist/$ASSET" "$VERSION"

gh release create "$VERSION" "dist/$ASSET" \
  --repo "$FULL_NAME" \
  --title "${VERSION} — Initial source/build-enablement release" \
  --notes-file RELEASE_NOTES.md \
  --latest

echo
echo "Repository: https://github.com/$FULL_NAME"
echo "Release:    https://github.com/$FULL_NAME/releases/tag/$VERSION"
echo "Asset:      $ROOT/dist/$ASSET"
