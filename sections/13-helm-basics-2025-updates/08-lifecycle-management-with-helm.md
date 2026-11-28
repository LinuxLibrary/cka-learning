# Lifecycle management with Helm

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Lifecycle-management-with-Helm/page.md

> Helm release lifecycle management covering installs, revisions, upgrades, rollbacks, and safe handling of persistent data with backups, hooks, and chart specific upgrade requirements

In this lesson we'll cover lifecycle management with Helm: what a release is, how Helm tracks revisions, how to perform upgrades and rollbacks, and how to handle persistent data safely during those operations. We'll use concrete examples (Bitnami charts) and show the exact commands and outputs so you can reproduce the workflow.

Before you begin, make sure you have Helm and kubectl installed and your `KUBECONFIG` points to a working cluster. See the [Helm installation guide](https://helm.sh/docs/intro/install/) and [Kubernetes setup docs](https://kubernetes.io/docs/tasks/tools/) for more details.

![A dark presentation slide with the text "Lifecycle Management" on the left. On the right is the Helm logo — a stylized ship wheel icon with the word "HELM."](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Lifecycle-management-with-Helm/helm-lifecycle-management-slide.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=47fb753794aa2f0250855c9ac98505cd)

What does "lifecycle management" mean in Helm terms?

* A Helm release represents an installed chart and the Kubernetes objects it created.
* Because Helm records which objects belong to a release, it can upgrade, downgrade (rollback), and uninstall a release without affecting other releases — even if they come from the same chart.
* Helm tracks revisions for each release so you can inspect history and restore previous manifest states.

For example, you can install the same chart twice and manage each installation independently:

```bash theme={null}
$ helm install my-site bitnami/wordpress
$ helm install my-SECOND-site bitnami/wordpress
```

Next, we'll create a release and walk through lifecycle operations.

Installing a specific chart version
You can install a specific chart version with the `--version` flag. In this example we install an older Bitnami NGINX chart to see an upgrade in action:

```bash theme={null}
$ helm install nginx-release bitnami/nginx --version 7.1.0
```

After the release is created, find the pod and inspect its container image to identify the NGINX version:

```bash theme={null}
$ kubectl get pods

NAME                             READY   STATUS              RESTARTS   AGE
nginx-release-687cdd5c75-ztn2n   0/1     ContainerCreating   0          13s
```

```bash theme={null}
$ kubectl describe pod nginx-release-687cdd5c75-ztn2n

Containers:
  nginx:
    Container ID:   docker://81bb5ad6b5...
    Image:          docker.io/bitnami/nginx:1.19.2-debian-10-r28
    Image ID:       docker-pullable://bitnami/nginx@sha256:2fcaf026b8acb7a...
    Port:           8080/TCP
    Host Port:      0/TCP
    State:          Running
```

This release is running NGINX 1.19.2 (an older app version). Upgrading the release will move it to a newer chart / app version.

Upgrading a release
To upgrade a release, tell Helm which release to upgrade and which chart (or chart version) to use. Helm computes the delta between current and desired manifests and applies the necessary changes.

```bash theme={null}
$ helm upgrade nginx-release bitnami/nginx
```

Helm returns details including the new revision:

```bash theme={null}
Release "nginx-release" has been upgraded. Happy Helming!
NAME: nginx-release
LAST DEPLOYED: Mon Nov 15 19:25:55 2021
NAMESPACE: default
STATUS: deployed
REVISION: 2
TEST SUITE: None
NOTES:
CHART NAME: nginx
CHART VERSION: 9.5.13
APP VERSION: 1.21.4
```

During the upgrade the old pod is terminated and a new pod is created. Confirm the new pod and the updated image:

```bash theme={null}
$ kubectl get pods

NAME                                        READY   STATUS    RESTARTS   AGE
nginx-release-7b78f4fdcd-2zr7k              1/1     Running   0          2m50s
```

```bash theme={null}
$ kubectl describe pod nginx-release-7b78f4fdcd-2zr7k

Containers:
  nginx:
    Image:          docker.io/bitnami/nginx:1.21.4-debian-10-rXX
    Image ID:       docker-pullable://bitnami/nginx@sha256:...
    Port:           8080/TCP
    State:          Running
```

Helm tracks this change as a new revision (revision 2 in this example), and you can list or inspect release history.

Useful Helm commands

| Purpose | Command |
| - | - |
| List all releases | `helm list` |
| Show release history | `helm history <release-name>` |
| Rollback to a previous revision | `helm rollback <release-name> <revision>` |

Examples:

```bash theme={null}
$ helm list

NAME            NAMESPACE   REVISION    STATUS     CHART           APP VERSION
nginx-release   default     2           deployed   nginx-9.5.13    1.21.4
```

```bash theme={null}
$ helm history nginx-release

REVISION  UPDATED                  STATUS       CHART           APP VERSION   DESCRIPTION
1         Mon Nov 15 19:20:51 2021  superseded   nginx-7.1.0     1.19.2        Install complete
2         Mon Nov 15 19:25:55 2021  deployed     nginx-9.5.13    1.21.4        Upgrade complete
```

Rolling back a release
If the upgrade introduced an undesired change, Helm can rollback to a previous revision. Rollback re-applies the manifest state of a prior revision and Helm records the rollback as a new revision:

```bash theme={null}
$ helm rollback nginx-release 1
```

Helm confirms success:

```bash theme={null}
Rollback was a success! Happy Helming!
```

The history will show the rollback action as a new revision:

```bash theme={null}
$ helm history nginx-release

REVISION  UPDATED                  STATUS        CHART           APP VERSION   DESCRIPTION
1         Mon Nov 15 19:20:51 2021  superseded    nginx-7.1.0     1.19.2        Install complete
2         Mon Nov 15 19:25:55 2021  superseded    nginx-9.5.13    1.21.4        Upgrade complete
3         Mon Nov 15 19:30:00 2021  deployed      nginx-7.1.0     1.19.2        Rollback to 1
```

Important: rollbacks restore Kubernetes resource manifests (Deployments, StatefulSets, Services, etc.), not the runtime data stored on persistent volumes.

Helm rollbacks operate on resource manifests. For persistent data (databases, PVs), you must use backups or chart hooks that perform data snapshots and restores. See chart-specific documentation for safe upgrade/rollback procedures.

Handling chart-specific upgrade requirements and credentials
Some charts enforce supplying existing credentials or parameters during upgrades to prevent accidental data loss or misconfiguration. For example, Bitnami's WordPress chart requires current passwords during an upgrade; otherwise Helm will fail and instruct how to retrieve and pass the existing passwords:

```bash theme={null}
$ helm upgrade wordpress-release bitnami/wordpress

Error: UPGRADE FAILED: template: wordpress/templates/NOTES.txt:83:4: executing "wordpress/templates/NOTES.txt" at <include "common.errors.upgrade.passwords.empty" (dict "validationErrors" $passwordValidationErrors "context" $)>: error calling include: template: wordpress/charts/common/templates/_errors.tpl:21:48: executing "common.errors.upgrade.passwords.empty" at <fail>: error calling fail:
PASSWORDS ERROR: You must provide your current passwords when upgrading the release.
        Note that even after reinstallation, old credentials may be needed as they may be kept in persistent volume claims.
        Further information can be obtained at https://docs.bitnami.com/general/how-to/troubleshoot-helm-chart-issues/#credential-errors-while-upgrading-chart-releases

'wordpressPassword' must not be empty, please add '--set wordpressPassword=$WORDPRESS_PASSWORD' to the command. To get the current value:

    export WORDPRESS_PASSWORD=$(kubectl get secret --namespace "default" wordpress-release -o jsonpath="{.data.wordpress-password}" | base64 --decode)

'mariadb.auth.rootPassword' must not be empty, please add '--set mariadb.auth.rootPassword=$MARIADB_ROOT_PASSWORD' to the command. To get the current value:

    export MARIADB_ROOT_PASSWORD=$(kubectl get secret --namespace "default" wordpress-release-mariadb -o jsonpath="{.data.mariadb-root-password}" | base64 --decode)

'mariadb.auth.password' must not be empty, please add '--set mariadb.auth.password=$MARIADB_PASSWORD' to the command. To get the current value:

    export MARIADB_PASSWORD=$(kubectl get secret --namespace "default" wordpress-release-mariadb -o jsonpath="{.data.mariadb-password}" | base64 --decode)
```

This requirement exists because upgrades that touch databases or other external systems may need administrative credentials to perform schema migrations or data transformations. To handle these situations safely:

* Inspect chart documentation and default values (`helm show values <chart>`) before upgrading.
* Use `--set` or a values file to supply required parameters.
* For databases or PV-backed workloads, take consistent backups before upgrading.

Use hooks or external backup tooling
For workloads that store critical data, use pre-upgrade hooks for snapshots or external backups. Hooks can run jobs to snapshot databases or copy data to external storage and can also be used to validate or prepare the system before applying new manifests.

![A dark diagram showing a Kubernetes pod labeled "wordpress-release" with a "Revision: 1" badge. A dotted arrow points from the pod to a red stacked-database icon, indicating external storage.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Lifecycle-management-with-Helm/wordpress-release-pod-revision1-external-storage.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=0d48071f23d9d52b46e61eeb8a40b1cc)

Summary — best practices for Helm lifecycle management

* Treat Helm releases as the source of truth for Kubernetes resource declarations.
* Use `helm history` and `helm rollback` to inspect and revert manifest-level changes.
* For data-bearing applications:
  * Read chart docs for upgrade-time requirements (passwords, migrations).
  * Take consistent backups (snapshots, database dumps) before upgrades.
  * Consider chart hooks or external operators for safe migrations and restores.
* Automate testing of upgrades in staging before applying them in production.

References and further reading

* [Helm Documentation](https://helm.sh/docs/)
* [Kubernetes Concepts](https://kubernetes.io/docs/concepts/)
* [Bitnami Helm Charts Docs](https://bitnami.com/kubernetes)
* [Backing up Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#backing-up-and-restoring)

That covers the essentials of lifecycle management with Helm: installs create releases, Helm tracks revisions, upgrades and rollbacks operate on manifests, and persistent data requires explicit backup/restore planning. Happy Helming!

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/8d9213b8-0a2f-4c2e-8209-8d1dbcd13615)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/da5fa576-a6b2-4066-8d87-22e4a56b0105)
