# Helm Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Helm-Introduction/page.md

> Introduction to Helm, explaining how it packages Kubernetes manifests into charts with configurable values for installing, upgrading, rolling back, and managing applications.

Kubernetes is powerful at running and scaling containerized applications, but managing the many interdependent resources that make up an application can become tedious for humans. A typical application deployed to Kubernetes — such as WordPress — often requires multiple resources that must be created, updated, and deleted in coordination.

## Common Kubernetes objects for a WordPress site

* Deployment (for Pods such as MySQL and the web server)
* PersistentVolume (PV) and PersistentVolumeClaim (PVC) for database storage
* Service to expose the web server
* Secret to store sensitive credentials (admin password, API keys)
* Jobs, CronJobs, or backup resources for maintenance tasks

| Resource | Purpose | Example / Tip |
| -: | - | - |
| Deployment | Runs and manages Pods | Use labels and selectors to let Services target the correct Pods |
| PersistentVolume / PVC | Persistent storage for databases and files | PVC requests storage; PV provides the backing storage |
| Service | Network access and load-balancing to Pods | Ensure the Service `selector` matches Pod labels |
| Secret | Store credentials and sensitive data | `data` values must be base64-encoded |
| Job / CronJob | One-off or scheduled tasks | Useful for backups, migrations, etc. |

Below are example manifests for these objects and the kubectl commands to apply them. These examples show the manual, file-per-object approach that becomes hard to maintain across upgrades.

### Example Secret (base64-encoded data)

```yaml theme={null}
# wp-secret.yaml
apiVersion: v1
kind: Secret
metadata:
  name: wordpress-admin-password
type: Opaque
data:
  password: CalksdIkeBGmxcv23kjsdlkjr==
```

Apply:

```bash theme={null}
$ kubectl apply -f wp-secret.yaml
```

Note: when using `data:` in a Secret, values must be base64-encoded (for example: `echo -n 'your-password' | base64`).

### Example Service

```yaml theme={null}
# wp-svc.yaml
apiVersion: v1
kind: Service
metadata:
  name: wordpress
  labels:
    app: wordpress
spec:
  ports:
    - port: 80
  selector:
    app: wordpress
    tier: frontend
  type: LoadBalancer
```

Apply:

```bash theme={null}
$ kubectl apply -f wp-svc.yaml
```

Tip: Ensure the Service `selector` labels match the Pod template labels and that the Service port aligns with the container's exposed port.

### Example PersistentVolumeClaim

```yaml theme={null}
# wp-pvc.yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: wp-pv-claim
  labels:
    app: wordpress
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 20Gi
```

Apply:

```bash theme={null}
$ kubectl apply -f wp-pvc.yaml
```

### Example Deployment

```yaml theme={null}
# wp-deploy.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: wordpress-mysql
  labels:
    app: wordpress
spec:
  selector:
    matchLabels:
      app: wordpress
      tier: mysql
  strategy:
    type: Recreate
  template:
    metadata:
      labels:
        app: wordpress
        tier: mysql
    spec:
      containers:
        - name: mysql
          image: mysql:5.6
          # Add env, volumeMounts, ports, etc., as needed
```

Apply:

```bash theme={null}
$ kubectl apply -f wp-deploy.yaml
```

### Example PersistentVolume

```yaml theme={null}
# wp-pv.yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv0003
spec:
  capacity:
    storage: 20Gi
  volumeMode: Filesystem
  accessModes:
    - ReadWriteOnce
  # storageClassName, hostPath, nfs, or other volume source goes here
```

Apply:

```bash theme={null}
$ kubectl apply -f wp-pv.yaml
```

Two months later you may need to change storage size, update images, modify labels, or rotate credentials. That often means editing many YAML files and reapplying them. Deleting the application requires remembering every related object — unless you tracked them very carefully.

Some teams try to solve this by combining everything into a single multi-document YAML file. While that centralizes resources, it quickly becomes difficult to search, edit, and maintain.

### Example multi-document YAML (single file)

```yaml theme={null}
# wordpress-app.yaml (multi-document)
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: wp-pv-claim
  labels:
    app: wordpress
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 20Gi
---
apiVersion: v1
kind: Service
metadata:
  name: wordpress
  labels:
    app: wordpress
spec:
  ports:
    - port: 80
  selector:
    app: wordpress
    tier: frontend
  type: LoadBalancer
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv0003
spec:
  capacity:
    storage: 20Gi
  volumeMode: Filesystem
  accessModes:
    - ReadWriteOnce
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: wordpress-mysql
  labels:
    app: wordpress
spec:
  selector:
    matchLabels:
      app: wordpress
      tier: mysql
  strategy:
    type: Recreate
  template:
    metadata:
      labels:
        app: wordpress
        tier: mysql
    spec:
      containers:
        - name: mysql
          image: mysql:5.6
```

Searching within and maintaining a long multi-document YAML still forces you to micromanage each resource.

Enter Helm.

## What Helm solves

Helm reframes a Kubernetes application as a single package — a chart — that groups related manifests and exposes configuration points through a `values.yaml`. Helm is often described as the package manager for Kubernetes because it automates installing, upgrading, and uninstalling collections of Kubernetes resources as a single release.

Benefits of using Helm:

* Package multiple Kubernetes manifests as a chart
* Centralize configuration in `values.yaml`
* Install, upgrade, rollback, and uninstall via simple commands
* Track release revisions, enabling safe rollbacks
* Reuse charts across environments (dev/stage/prod) by supplying different values files

Think of installing software on your desktop: you run an installer rather than copying individual files. Helm acts similarly for Kubernetes manifests — with added versioning and lifecycle management.

### Centralized configuration example (`values.yaml`)

```yaml theme={null}
# values.yaml
wordpressUsername: user

## Application password
## Defaults to a random 10-character alphanumeric string if not set
## Admin email
wordpressEmail: user@example.com

## First name
wordpressFirstName: FirstName

## Last name
wordpressLastName: LastName

## Blog name
wordpressBlogName: "User's Blog!"
```

### Common Helm commands

| Action | Command example | Description |
| - | - | - |
| Install a release | `helm install <release-name> <chart> --values values.yaml` | Installs the chart as a release |
| Upgrade a release | `helm upgrade <release-name> <chart> --values values.yaml` | Applies new values or chart changes |
| Roll back | `helm rollback <release-name> <revision-number>` | Reverts to a previous revision |
| Uninstall | `helm uninstall <release-name>` | Removes all objects created for the release |

Helm tracks releases and revisions. That lets you upgrade or rollback an application with a single command instead of manually editing multiple manifests. Helm also handles uninstalling by removing all objects that were part of a release.

By treating your Kubernetes deployment as an application package rather than a set of independent YAML files, Helm reduces repetitive edits and the chance of human error. The rest of this guide will dive deeper into chart structure, templating, the `values.yaml` schema, and practical workflows for installing, upgrading, and rolling back releases.

## Links and references

* [Kubernetes Basics](https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/)
* [Helm Documentation](https://helm.sh/docs/)
* [Kubernetes Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/f0d13ea9-2773-40ad-ab04-1c465c045164)
