# InstallationSetup

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/InstallationSetup/page.md

> Guide to installing configuring and verifying Kustomize on Linux macOS and Windows including prerequisites installation methods troubleshooting and basic post install checks for Kubernetes manifest management

In this lesson we cover installing and configuring Kustomize so you can manage Kubernetes manifests with overlays and composition.

Prerequisites:

| Requirement | Why it matters |
| - | - |
| A running Kubernetes cluster | Needed to apply manifests created or modified with Kustomize |
| `kubectl` installed and configured | `kubectl` is required to interact with your cluster and apply generated resources |
| Access to install binaries on your machine | To place the `kustomize` binary on your `PATH` |

Recommended quick checks before installing:

* Confirm `kubectl` can reach your cluster: `kubectl cluster-info` or `kubectl get nodes`
* Verify your default context: `kubectl config current-context`

Supported platforms: Linux, macOS, and Windows.

Install using the maintainers' installer script
The Kustomize maintainers provide a small installer script that detects your OS and downloads an appropriate binary. Run this command in your terminal to download and execute the installer:

```bash theme={null}
curl -s "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh" | bash
```

This script downloads and installs the `kustomize` binary for you. On many systems it will move the binary into a directory on your `PATH`. If the script does not modify `PATH`, you may need to move the binary manually (for example, `sudo mv kustomize /usr/local/bin && sudo chmod +x /usr/local/bin/kustomize`).

Verify the installation
After installation, confirm Kustomize is available and view the installed version:

```bash theme={null}
kustomize version --short
# Example output:
# kustomize/v4.4.1 2021-11-11T23:36:27Z
```

If the command does not produce output similar to the example above, try the following troubleshooting steps:

* Close and reopen your terminal (or log out and back in) to refresh environment variables.
* Ensure the directory containing `kustomize` is on your `PATH` (e.g., `echo $PATH` on macOS/Linux or `echo %PATH%` on Windows).
* Move the binary to a standard directory on PATH: `sudo mv kustomize /usr/local/bin && sudo chmod +x /usr/local/bin/kustomize`.
* Re-run `kustomize version --short` after making changes.

Alternative installation methods
If you prefer package managers or manual downloads, here are common alternatives:

| Platform | Method | Example |
| -: | - | - |
| macOS | Homebrew | `brew install kustomize` |
| Windows | Scoop / Chocolatey | `scoop install kustomize` or `choco install kustomize` |
| Any OS | GitHub releases | Download prebuilt binary from the [kustomize GitHub Releases](https://github.com/kubernetes-sigs/kustomize/releases) page |

If you prefer not to execute a remote script directly, download the installer script first, inspect it, and then run it locally:

```bash theme={null}
curl -O "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh"
# inspect the downloaded file, then run:
bash install_kustomize.sh
```

Basic post-install checks

* Confirm `kubectl` and `kustomize` versions:
  * `kubectl version --client --short`
  * `kustomize version --short`
* Try generating resources from a simple kustomization: create a `kustomization.yaml` and run `kustomize build .` to validate the binary works and outputs YAML.

Links and references

* Kustomize GitHub repository: [https://github.com/kubernetes-sigs/kustomize](https://github.com/kubernetes-sigs/kustomize)
* Kubernetes documentation: [https://kubernetes.io/docs/](https://kubernetes.io/docs/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/031e84b8-bcbc-4f39-94d6-66d93b05bddc/lesson/14461618-374d-4ca2-983d-5ef86944661d)
