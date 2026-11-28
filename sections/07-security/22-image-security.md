# Image Security

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Image-Security/page.md

> Explains container image naming, private registries, Docker and Kubernetes authentication for pulling private images, imagePullSecrets, and best practices for secure, reproducible image deployment

In this lesson we cover how container image names work, how to use secure/private registries, and how to configure Kubernetes pods to pull images that require authentication.

![A presentation slide titled "Image Security" with a dark-blue curved panel on the right containing an icon of a photo and a shield with a checkmark. The lower-left corner shows a small "© Copyright KodeKloud" notice.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Security/Image-Security/image-security-photo-shield-slide.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=665cacfb01a9b57bfb08c6498ccbedcf)

## Image name format (Docker/OCI naming convention)

Container image names follow the general pattern:

\[registry-host\[:port]/]\[namespace/]repository\[:tag]

Breakdown:

| Component | Meaning | Example / Notes |
| - | -: | - |
| registry-host\[:port] | Optional hostname (and port) of the registry | `docker.io`, `gcr.io`, `private-registry.io:5000` |
| namespace | Optional account or organization | `library` (default for official images), `myorg` |
| repository | The image name | `nginx`, `myapp` |
| tag | Optional image tag or digest | `:latest` (default when omitted), `:1.19`, `@sha256:<digest>` |

Examples:

* `nginx`\
  Equivalent to `docker.io/library/nginx:latest`
* `myorg/webapp:1.0`\
  Pulls `webapp` from `docker.io/myorg` with tag `1.0`
* `gcr.io/my-project/my-image:stable`\
  Pulls from Google Container Registry

Why this matters: omitting parts of the name triggers defaults (Docker Hub + `library` namespace + `latest` tag), so being explicit improves reproducibility and security.

## Common registries

| Registry | Hostname | Notes |
| - | - | - |
| Docker Hub | `docker.io` | Public registry with Official Images in the `library` namespace. ([https://hub.docker.com](https://hub.docker.com)) |
| Google Container Registry | `gcr.io` | Often used for Kubernetes images (`gcr.io/kubernetes-e2e-test-images/...`). ([https://cloud.google.com/container-registry](https://cloud.google.com/container-registry)) |
| Amazon ECR | — | Private registry service on AWS. ([https://aws.amazon.com/ecr/](https://aws.amazon.com/ecr/)) |
| Azure Container Registry | — | Private registry service on Azure. ([https://azure.microsoft.com/en-us/services/container-registry/](https://azure.microsoft.com/en-us/services/container-registry/)) |
| Harbor | — | Self-hosted registry solution. ([https://goharbor.io](https://goharbor.io)) |

Public registries provide easy access, but for proprietary or internal images prefer a private registry with access control.

## Pulling private images with Docker (local)

Before running an image from a private registry with Docker locally, authenticate:

```bash theme={null}
docker login private-registry.io
# supply username and password when prompted
docker run private-registry.io/apps/internal-app:latest
```

This stores credentials in your local Docker config so the Docker client can authenticate when pulling.

## Kubernetes: pulling images from a private registry

The kubelet running on worker nodes must authenticate to the registry to pull private images. Kubernetes supports this via a secret of type `kubernetes.io/dockerconfigjson` (created with `kubectl create secret docker-registry`) and referencing that secret from Pod specs using `imagePullSecrets`.

Create the registry secret (replace server/username/password/email with real values):

```bash theme={null}
kubectl create secret docker-registry regcred \
  --docker-server=private-registry.io \
  --docker-username=registry-user \
  --docker-password=registry-password \
  --docker-email=registry-user@org.com
```

Reference that secret from a Pod manifest:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx-pod
spec:
  containers:
    - name: nginx
      image: private-registry.io/apps/internal-app:latest
  imagePullSecrets:
    - name: regcred
```

When Kubernetes creates this Pod, the kubelet on the node will use the credentials in `regcred` to authenticate to `private-registry.io` and pull the specified image.

Make sure the `docker-registry` secret exists in the *same namespace* as the Pod. If you don't create the secret in the Pod's namespace, Kubernetes cannot find it to use for image pulls.

## Best practices for image security

* Use explicit fully qualified image names (registry + namespace + tag or digest) to avoid unintended pulls from public registries.
* Prefer immutable references (image digests, e.g. `@sha256:...`) for production to ensure exact image content.
* Restrict registry access using strong credentials or IAM-based authentication (e.g., AWS IAM for ECR, GCP IAM for GCR).
* Scan images for vulnerabilities before deploying (CI/CD integration).
* Keep secrets scoped to the namespace that needs them and follow least privilege.

## References and further reading

* Kubernetes docs: Pull an image from a private registry — [https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/](https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/)
* Docker Hub — [https://hub.docker.com](https://hub.docker.com)
* Google Container Registry — [https://cloud.google.com/container-registry](https://cloud.google.com/container-registry)
* Amazon ECR — [https://aws.amazon.com/ecr/](https://aws.amazon.com/ecr/)
* Azure Container Registry — [https://azure.microsoft.com/en-us/services/container-registry/](https://azure.microsoft.com/en-us/services/container-registry/)
* Harbor — [https://goharbor.io](https://goharbor.io)

That concludes this lesson. Practice exercises are available to reinforce these concepts.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/bc0607ce-e843-43ab-9444-a46dab7b7339)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/fe2eb504-d1e6-44d1-bc0d-ba35f1fdcc12)
