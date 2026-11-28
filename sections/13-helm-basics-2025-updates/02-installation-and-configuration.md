# Installation and Configuration

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Installation-and-Configuration/page.md

> Guide to installing and configuring Helm on Linux, macOS, and Windows, including prerequisites, installation methods, verification commands, and troubleshooting for Kubernetes cluster access

This lesson covers the prerequisites and common installation methods for Helm, plus quick verification steps to confirm Helm can talk to your Kubernetes cluster.

Prerequisites

* A running Kubernetes cluster (local or remote).
* `kubectl` installed and configured on your workstation, with the correct cluster context selected in your kubeconfig so Helm targets the intended cluster.

Before installing Helm, confirm `kubectl` can reach your cluster. For example, `kubectl get nodes` should return the cluster nodes and not an error. If `kubectl` fails, fix your kubeconfig or cluster access before proceeding.

![A dark presentation slide showing the Helm logo on the right and the text "Install & Configuration" on the left.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Installation-and-Configuration/helm-install-configuration-slide.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=57a1c9512ff45634a16fbab689f9c03a)

Supported platforms

* Linux, macOS, and Windows are supported.
* Choose an installer that matches your OS and distribution.

Common installation methods (Linux-focused)
Below is a concise summary of common Linux installation options and when to use them.

| Method | Use case | Notes / Example |
| - | - | - |
| Snap | Ubuntu and other distributions with snapd | Use `--classic` to allow access to `~/.kube/config` |
| APT (Debian/Ubuntu) | Debian-family systems where you want a signed, managed package | Add Helm APT repo and signing key (recommended) |
| pkg | FreeBSD and pkg-based systems | Install via the system package manager |

Example installation commands (Linux)

```bash theme={null}
# Snap (Ubuntu / distributions with snapd)
sudo snap install helm --classic

# Debian/Ubuntu (recommended: signed keyring + repository)
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates gnupg

# Download and add Helm signing key, then add the repo
curl https://baltocdn.com/helm/signing.asc | sudo gpg --dearmor -o /usr/share/keyrings/helm.gpg
echo "deb [signed-by=/usr/share/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" | sudo tee /etc/apt/sources.list.d/helm-stable-debian.list > /dev/null

sudo apt-get update
sudo apt-get install -y helm

# pkg (e.g., FreeBSD)
sudo pkg install helm
```

Other platforms

* macOS: install with Homebrew (`brew install helm`). See Homebrew docs: [https://brew.sh](https://brew.sh)
* Windows: use Chocolatey, or download binaries from Helm releases: [https://github.com/helm/helm/releases](https://github.com/helm/helm/releases)

Quick verification
After installation, run the following to verify Helm is installed and can access the cluster:

1. Check Helm client and server versions:

```bash theme={null}
helm version
```

2. Confirm Helm can list releases in the cluster:

```bash theme={null}
helm list --all-namespaces
```

3. If you added a repo, update and list repos:

```bash theme={null}
helm repo add stable https://charts.helm.sh/stable
helm repo update
helm repo list
```

Troubleshooting tips

* If `helm` commands fail with authentication or connectivity errors, confirm `kubectl` works first:
  * `kubectl config current-context`
  * `kubectl get nodes`
* On systems using snap, omit `--classic` only if you intentionally want strict sandboxing and have arranged alternative kubeconfig access.

References and further reading

* Official Helm documentation: [https://helm.sh/docs/](https://helm.sh/docs/)
* Helm releases (binaries): [https://github.com/helm/helm/releases](https://github.com/helm/helm/releases)
* Homebrew: [https://brew.sh](https://brew.sh)
* Chocolatey: [https://chocolatey.org/install](https://chocolatey.org/install)

Practice exercise
Install Helm on your workstation using one of the methods above, then verify:

* `helm version` returns the client and (if applicable) server version,
* `helm list --all-namespaces` runs without cluster-access errors.

That completes this section — move on once Helm is installed and verified to communicate with your Kubernetes cluster.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/c51c3be3-4f45-4e06-b304-7b38d66e076d)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/8443e601-9fef-4eec-999b-484482325bf0)
