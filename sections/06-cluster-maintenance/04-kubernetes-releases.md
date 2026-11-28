# Kubernetes Releases

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Kubernetes-Releases/page.md

> Explains Kubernetes release management, semantic versioning, release cadence, pre release stages, release artifacts, component compatibility, and where to find release notes and downloads.

This article explains how Kubernetes manages software releases, how to read Kubernetes version numbers, and where to find release artifacts and compatibility guidance.

## Check the cluster version

When you install a Kubernetes cluster, each node runs a specific Kubernetes version. To see the version for each node, run:

```bash theme={null}
kubectl get nodes
```

Example output:

```bash theme={null}
$ kubectl get nodes
NAME           STATUS   ROLES          AGE   VERSION
controlplane   Ready    control-plane  14m   v1.33.0
node01         Ready    <none>         13m   v1.33.0
```

This shows the cluster is running `v1.33.0`.

## Semantic versioning in Kubernetes

Kubernetes follows semantic versioning with three components: major, minor, and patch.

| Version segment | Meaning | Typical frequency / notes |
| - | - | - |
| Major (X.y.z) | Breaking changes. Very rare. | Only when incompatible API/behavior changes are introduced. |
| Minor (x.Y.z) | New features and functionality. | New minor releases typically arrive about every 3 months. |
| Patch (x.y.Z) | Bug fixes and security patches. | Issued as needed; more frequent than minor releases. |

Minor releases introduce capabilities and API changes; patch releases address bugs and security fixes to improve stability.

![The image shows a software version label "v1.33.0" with pointers marking the major, minor, and patch components. Underneath, "Minor" lists Features and Functionalities while "Patch" notes Bug Fixes.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Kubernetes-Releases/semver-minor-features-patch-bugfixes.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=fb69aa7f132fdbb73ded34eadcda9ac0)

## Release cadence and history

Kubernetes has maintained a steady release cadence since the first v1.0 release in July 2015. Minor versions are released regularly; for example, v1.20 shipped in December 2020 and v1.33 in April 2025.

Approximate timeline of notable releases:

![A vertical timeline on a dark blue background showing software release milestones with white dots and blue rounded date labels (e.g., Mar 2015 v0.12, June 2015 v0.20, Dec 2016 v1.5, March 2018 v1.10, Dec 2020 v1.20, April 2025 v1.33). The dates and version numbers are placed along a centered vertical line.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Kubernetes-Releases/vertical-software-release-timeline.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=40774f8762cd6e4e004a2add3dfbe309)

## Alpha, Beta, and Stable (GA) stages

Before features reach general availability (GA), they typically progress through these stages:

* Alpha: experimental and often disabled by default. Features may change or be removed.
* Beta: more stable and usually enabled by default; behavior is well-tested.
* Stable / GA: production-ready, supported, and unlikely to change in incompatible ways.

Release notes and GitHub releases list these pre-release stages for features and component changes. See the Kubernetes Releases page for changelogs and downloadable assets:

* [Kubernetes GitHub releases](https://github.com/kubernetes/kubernetes/releases)

![A screenshot of a webpage showing the Kubernetes "Release History" with version details for 1.33 and 1.32. A highlighted button below shows the GitHub URL "https://github.com/kubernetes/kubernetes/releases."](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Kubernetes-Releases/kubernetes-release-history-1-33-github.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=e1aa9002db72ec77729e2b67888f6529)

## Release artifacts and component versioning

When you download an official Kubernetes release (for example, `kubernetes.tar.gz`) and extract it, the archive contains binaries built for that exact release version. Typical binaries include:

* `kube-apiserver`
* `kube-controller-manager`
* `kube-scheduler`
* `kubelet`
* `kube-proxy`
* `kubectl`

Some ecosystem components are versioned and released independently of the core Kubernetes version. Notable examples:

| Component | Versioning | Why it matters |
| -: | -: | - |
| etcd | Independently released | Kubernetes documents minimum and tested `etcd` versions required by a given Kubernetes release |
| CoreDNS | Independently released | CoreDNS releases follow their own cadence and compatibility matrix |

Before upgrading or installing a specific Kubernetes release, always check the release notes for supported `etcd` and CoreDNS versions to ensure component compatibility.

![A stylized diagram of Kubernetes components showing colored blocks for kube-apiserver, controller-manager, kube-scheduler, kubelet, kube-proxy and kubectl, each labeled v1.XX.Y. Below are etcd Cluster (v3.2.18) and CoreDNS (v1.1.3) with a version icon at the top.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Cluster-Maintenance/Kubernetes-Releases/kubernetes-components-etcd-coredns-diagram.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=e38addcb8cf2b0782f16da758a4bfbf5)

## Further reading and references

* [Kubernetes Documentation — Releases](https://kubernetes.io/releases/)
* [Kubernetes GitHub Releases](https://github.com/kubernetes/kubernetes/releases)
* [etcd Documentation](https://etcd.io/docs/)
* [CoreDNS GitHub](https://github.com/coredns/coredns)

Performing Kubernetes cluster upgrades is a separate, in-depth topic (planning, control-plane upgrade order, node upgrades, and rollback strategies) and is not covered in this article.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/51676566-4860-4564-ad8e-4723a266211e/lesson/a921e2c1-4e99-4956-bd68-13b79e99d269)
