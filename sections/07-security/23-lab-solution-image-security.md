# Lab Solution Image Security

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Image-Security/page.md

> Guide to configure Kubernetes to pull container images from a private Docker registry by creating a docker-registry Secret and adding imagePullSecrets to a Deployment to enable authenticated image pulls.

In this lab you will configure Kubernetes to pull images from a private Docker registry by creating a `docker-registry` Secret and referencing it from a Deployment using `imagePullSecrets`. This walkthrough preserves the original sequence of actions: inspect the Deployment, update its image to point at the private registry, observe the pull failure, create the Secret, then add `imagePullSecrets` so pods can successfully pull the image.

## Which Secret type is required?

Use the `docker-registry` Secret type to store credentials for authenticating to a Docker registry.

Use a `docker-registry` Secret when Kubernetes needs to pull images from a private registry. This Secret stores the registry server, username, password (or token), and email address to authenticate image pulls.

***

## 1) Inspect the current Deployment and image

List Deployments and describe the `web` Deployment to see the container image currently in use:

```bash theme={null}
# list deployments
kubectl get deploy

# describe the web deployment to see the image currently in use
kubectl describe deploy web
```

Example relevant excerpt from the Deployment's pod template (trimmed for clarity):

```yaml theme={null}
spec:
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        imagePullPolicy: IfNotPresent
```

## 2) Update the Deployment to use a private registry image

Change the container image to reference the private registry at `myprivateregistry.com:5000`. Update the pod template to use:

```yaml theme={null}
spec:
  template:
    spec:
      containers:
      - name: nginx
        image: myprivateregistry.com:5000/nginx:alpine
        imagePullPolicy: IfNotPresent
```

Apply this change (for example with `kubectl edit deploy web` or by updating the manifest). The Deployment controller will start a rolling update and create a new ReplicaSet. Because the cluster lacks credentials for the private registry, the new pod will fail to pull the image.

Check pod status:

```bash theme={null}
kubectl get pods
```

Typical output showing the problem:

```text theme={null}
NAME                     READY   STATUS              RESTARTS   AGE
web-85fcf65896-rbsmq     0/1     ImagePullBackOff    0          20s
web-bd975bd87-jjbnx      1/1     Running             0          2m
web-bd975bd87-mf9vg      1/1     Running             0          2m
```

The pod events will show an image pull error (unauthorized or failed response) indicating credentials are required.

## 3) Create a docker-registry Secret with your registry credentials

Create a `docker-registry` Secret that Kubernetes can use to authenticate to `myprivateregistry.com:5000`:

```bash theme={null}
kubectl create secret docker-registry private-reg-cred \
  --docker-server=myprivateregistry.com:5000 \
  --docker-username=dock_user \
  --docker-password=dock_password \
  --docker-email=dock_user@myprivateregistry.com
```

This command creates a Secret named `private-reg-cred` in the current namespace.

## 4) Reference the Secret in the Deployment using imagePullSecrets

You must add the Secret under the pod `spec` (not inside a container). Patch the Deployment pod template to include `imagePullSecrets`:

```yaml theme={null}
spec:
  template:
    spec:
      imagePullSecrets:
      - name: private-reg-cred
      containers:
      - name: nginx
        image: myprivateregistry.com:5000/nginx:alpine
        imagePullPolicy: IfNotPresent
```

Add this by editing the Deployment:

```bash theme={null}
kubectl edit deploy web
# then under .spec.template.spec add:
# imagePullSecrets:
# - name: private-reg-cred
```

When you save the Deployment, the controller will perform another rolling update and attempt to pull images using the provided credentials.

Monitor rollout progress:

```bash theme={null}
kubectl rollout status deploy/web
kubectl get pods --watch
```

Example pod status after a successful image pull:

```text theme={null}
NAME                       READY   STATUS    RESTARTS   AGE
web-5f558bb687-dxthl       1/1     Running   0          28s
web-5f558bb687-qprgq       1/1     Running   0          30s
web-85fcf65896-rbsmq       0/1     Terminating   0      5m
```

You should see the old pods terminate as new pods successfully reach the `Running` state with images pulled from the private registry.

## Quick reference

| Topic | Details | Example / Command |
| - | - | - |
| Secret type to use | `docker-registry` stores server, username, password/token, and email | `kubectl create secret docker-registry private-reg-cred ...` |
| Where to add credentials | Under pod `spec` — `.spec.template.spec.imagePullSecrets` for Deployments | See YAML snippet above |
| Default registry | If no registry is specified (e.g. `nginx:alpine`), images are pulled from Docker Hub | [https://hub.docker.com/](https://hub.docker.com/) |
| Inspect rollout | Watch Deployment progress and pods | `kubectl rollout status deploy/web` / `kubectl get pods --watch` |

Do not store `docker-registry` Secrets (or raw credentials) in public Git repositories or in plaintext in version control. Use a secrets management system, encrypted manifests, or a CI/CD secrets store to keep credentials secure.

## Notes and reminders

* If you do not specify a registry (for example you use `nginx:alpine`), Kubernetes (the container runtime) pulls from Docker Hub by default.
* `imagePullSecrets` must be placed under the pod `spec` (`.spec.template.spec.imagePullSecrets` for Deployments).
* The secret name referenced in `imagePullSecrets` must match the Secret you created.
* Secrets are namespaced: ensure the Secret is in the same namespace as the Deployment or reference a properly namespaced Secret.

## Links and references

* [Kubernetes: Secrets — Types of Secrets](https://kubernetes.io/docs/concepts/configuration/secret/#secret-types)
* [Kubernetes: Pull an image from a private registry](https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/)
* [Docker Hub](https://hub.docker.com/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/ebf3d1f0-d521-4cc0-9abf-2cba44df245e)
