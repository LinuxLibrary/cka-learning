# A quick note about Helm2 vs Helm3

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/A-quick-note-about-Helm2-vs-Helm3/page.md

> Explains differences between Helm 2 and Helm 3, focusing on removal of Tiller and Helm 3's three-way merge for safer upgrades and rollbacks

Helm evolved as Kubernetes matured. Helm 1 and 2 launched when Kubernetes lacked some of today's core features (for example, mature RBAC and CRDs). As Kubernetes added those primitives, Helm could rely on the platform instead of running privileged server components.

A brief Helm history:

* Helm 1.0 — Feb 2016
* Helm 2.0 — Nov 2016
* Helm 3.0 — Nov 2019

![A dark-themed vertical timeline titled "Helm History" with circular markers for versions 1.0, 2.0, and 3.0. Each marker is paired with dates (Feb 2016, Nov 2016, Nov 2019) and a KodeKloud logo appears in the top corner.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/A-quick-note-about-Helm2-vs-Helm3/helm-history-vertical-timeline-kodekloud.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=0059c147ec95df7a6d2a533a6d2083ab)

Helm runs as a CLI client that interacts with a Kubernetes cluster. The most notable architectural change between Helm 2 and Helm 3 is the removal of Tiller — the server-side component that Helm 2 used to perform cluster operations.

* Helm 2: included a server-side component named Tiller. The Helm client communicated with Tiller, and Tiller acted against the Kubernetes API with broad cluster privileges.
* Helm 3: removed Tiller. The Helm client now talks directly to the Kubernetes API using the caller’s credentials. Kubernetes RBAC applies to the user or service account running the Helm commands.

This change simplified security and operational behavior: from Kubernetes’ standpoint, actions initiated by `helm` are governed by the same RBAC rules as `kubectl`.

In Helm 3 there is no Tiller. Helm runs as a client that talks directly to the Kubernetes API using the caller's credentials, so RBAC policies apply consistently.

Key differences at a glance:

![A dark-themed slide titled "Helm 2 vs Helm 3" comparing features: it shows Tiller present in Helm 2 but not in Helm 3, and the 3-way strategic merge patch present in Helm 3 but not in Helm 2.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/A-quick-note-about-Helm2-vs-Helm3/helm2-vs-helm3-tiller-3way-merge.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=5cc4adf7c64d94dd858a80262e8d7a5b)

Another major improvement in Helm 3 is smarter handling of upgrades and rollbacks using a three-way strategic merge patch. Understanding how Helm stores and computes release state is important for predictable upgrades and rollbacks.

Revisions and snapshots

* Each `helm install` creates a revision (a snapshot of the release state).
* `helm upgrade` creates a new revision.
* `helm rollback` creates another revision that reverts the release to a previous state.

How Helm 2 handled state and why it could be surprising

* Helm 2 stored release manifests as the historical source of truth inside Tiller.
* During upgrades or rollbacks, Helm 2 compared the stored release manifest (previous revision) with the newly rendered manifest (chart + values) to compute the diff.
* If an operator made manual changes directly in the cluster (for example `kubectl set image`), those live changes were not recorded in Tiller’s stored manifests. Helm 2’s rollback could therefore miss reverting manual changes because they weren’t represented in the stored release history.

Example (Helm 2-style expectations):

```yaml theme={null}
# revision 1 (original chart)
containers:
  - image: wordpress:4.8-apache
```

Commands:

```shell theme={null}
$ helm install wordpress ./wordpress-chart      # creates revision 1
$ helm upgrade wordpress ./wordpress-chart-v2  # creates revision 2
$ helm rollback wordpress 1                    # attempts to roll back to revision 1
```

Manual live change:

```shell theme={null}
$ kubectl set image deployment/wordpress wordpress=wordpress:5.8-apache
```

Because that manual change was not captured in Tiller’s stored manifests, Helm 2 rollback behavior could be surprising or incomplete.

Helm 3: three-way merge (chart, target revision, and live state)

* Helm 3 improves correctness by computing a three-way strategic merge using:
  1. The chart/resource definitions in the target revision you want to revert to.
  2. The chart/resource definitions in the currently deployed revision (the last stored release manifest).
  3. The live state of the resources in the cluster.

By including the live cluster state as an input, Helm 3 can:

* Preserve manual, intentional live changes where appropriate.
* Correctly compute patches to revert fields back to the target revision when needed.
* Make upgrades and rollbacks more resilient and predictable in environments where operators sometimes make direct edits.

Example sequence demonstrating Helm 3 behavior:

```yaml theme={null}
# revision 1 (stored by Helm)
containers:
  - image: wordpress:4.8-apache
```

Commands:

```shell theme={null}
$ helm install wordpress ./wordpress-chart      # creates revision 1
$ kubectl set image deployment/wordpress wordpress=wordpress:5.8-apache
$ helm rollback wordpress 1
```

Helm 3 will compare revision 1, the current revision, and the live cluster state. It will detect that the live image is `wordpress:5.8-apache` while revision 1 expects `wordpress:4.8-apache`, and will generate the necessary strategic patch to restore the desired revision state.

Upgrades with local changes

* Helm 2: manual changes on live objects were often overwritten or lost during upgrades because Helm only considered stored manifests and the chart diff.
* Helm 3: because the live state is an explicit input, Helm can avoid unintentionally discarding manual changes and can make more nuanced merge decisions during upgrades.

Comparison table

| Feature | Helm 2 | Helm 3 |
| - | - | - |
| Server-side component | Tiller (server inside cluster) | No Tiller (client-only) |
| Authentication model | Tiller controlled cluster access (Tiller RBAC) | Uses caller credentials; Kubernetes RBAC applies to the caller |
| Upgrade/rollback diff algorithm | Two-way (stored manifest vs rendered chart) | Three-way strategic merge (target revision, current revision, live state) |
| Handling of manual live changes | Often lost or ignored in diffs | Considered during merges; better preservation of manual edits |
| CRD / RBAC dependency | Implemented some features internally | Leverages Kubernetes-native CRDs and RBAC |

Further reading and references

* Helm official docs: [https://helm.sh/docs/](https://helm.sh/docs/)
* Kubernetes RBAC concepts: [https://kubernetes.io/docs/reference/access-authn-authz/rbac/](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)
* Helm 3 release notes: [https://helm.sh/blog/helm-3-released/](https://helm.sh/blog/helm-3-released/)

That's all for this lesson.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/0ce360eb-79c9-4e1a-9519-80ff28a8c3fe)
