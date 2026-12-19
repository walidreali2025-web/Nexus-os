# Build NEXUS OS Lite in GitHub Actions

This project includes a manual GitHub Actions workflow at `.github/workflows/build-lite.yml`. It uses a GitHub-hosted Ubuntu runner to build the Debian 13 (Trixie) amd64 live ISO, then attaches the ISO, checksum file, and build log to a **draft GitHub Release**. It does not publish an official release automatically.

## Before you start

- You need a GitHub account and permission to create a repository and run Actions.
- The workflow needs `contents: write` permission to create its draft release. That permission is declared in the workflow; repository policy may still restrict it.
- A public repository is the simplest option for free standard GitHub-hosted runner usage. A public repository makes the source code public, so do not upload personal information, passwords, access tokens, or private files. Private repositories may use included Actions compute and storage quotas depending on the account plan.
- The workflow requires internet access to install tools and download Debian packages.

## Set up the repository

1. Create a repository on GitHub named `nexus-os`.
2. Extract this project ZIP on your computer.
3. Upload the **contents** of the `nexus-os-phase1/` folder to the repository root. The `.github/workflows/build-lite.yml` file must remain in that exact path.
4. Commit the uploaded files to the default branch.

## Run the cloud build

1. Open the repository on GitHub and select **Actions**.
2. Select **Build NEXUS OS Lite ISO**.
3. Choose **Run workflow** and confirm.
4. Open the workflow run and inspect the logs. A successful source validation is not the same as a successful ISO build.
5. Open the repository's **Releases** page. The workflow creates a draft release containing the ISO, `SHA256SUMS.txt`, and build log. The draft is deliberately not an official/public release.
6. Download the ISO and checksum file, then verify the ISO locally with `sha256sum -c SHA256SUMS.txt` on Linux (or an equivalent SHA-256 checker on Windows).

## Important limits and expectations

- The workflow uses a GitHub-hosted `ubuntu-24.04` VM. Its resources differ from a 2 GB target computer; it is only the build machine.
- GitHub's documented standard hosted runner for public repositories provides 4 CPUs, 16 GB RAM, and 14 GB SSD. Disk capacity is the most likely cloud-build constraint for a live-build chroot, so the workflow reports disk space and removes some unused preinstalled toolchains first.
- GitHub Releases allow each asset to be under 2 GiB. The workflow stops with a clear error if the ISO reaches that limit.
- The workflow compiles the ISO but does **not** prove that the desktop boots or that it performs well with 2 GB RAM.
- After downloading the ISO, it still needs a QEMU/virtual-machine boot test with 2048 MiB RAM before calling NEXUS Lite boot-tested.
- If the build fails, open the failed workflow run and share the relevant error section and build log. Do not publish the draft release as a stable release.
