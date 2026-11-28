# Transformers Demo

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/Transformers-Demo/page.md

> Guide demonstrating Kustomize transformers and scope using Kubernetes overlays, showing commonLabels, namePrefix and nameSuffix, namespace, commonAnnotations, and image rewriting with examples

This lesson demonstrates common Kustomize transformers—`commonLabels`, `namePrefix`/`nameSuffix`, `namespace`, `commonAnnotations`—and the `images` transformer. The example repository layout has two component directories under a top-level `k8s/` directory:

* k8s/
  * api/
    * api-depl.yaml
    * api-service.yaml
    * kustomization.yaml
  * db/
    * db-depl.yaml
    * db-service.yaml
    * db-config.yaml
    * kustomization.yaml
  * kustomization.yaml (root)

Below are the important `kustomization.yaml` files and a step-by-step walkthrough showing how each transformer is applied and what resources it affects.

This guide focuses on transformer scope: where you place a transformer (root vs. subdirectory) determines which resources get modified. Use `kustomize build <dir>` to inspect the composed manifests after each change.

## Subdirectory kustomization files

Each component folder lists its own resources in a `kustomization.yaml`.

Example: `api/kustomization.yaml`

```yaml theme={null}
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
  - api-depl.yaml
  - api-service.yaml
```

Example: `db/kustomization.yaml`

```yaml theme={null}
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
  - db-config.yaml
  - db-depl.yaml
  - db-service.yaml
```

The root `kustomization.yaml` composes the API and DB overlays:

```yaml theme={null}
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
  - api/
  - db/
```

Run a build to view the combined manifests:

```console theme={null}
$ kustomize build k8s
```

## 1) Apply a global common label

To add the same label to every resource produced by the root composition, set `commonLabels` in the root `kustomization.yaml`:

```yaml theme={null}
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
  - api/
  - db/

commonLabels:
  department: engineering
```

Build and inspect the YAML—you'll see the label applied across resources:

```yaml theme={null}
apiVersion: v1
kind: ConfigMap
metadata:
  name: db-credentials
  labels:
    department: engineering
data:
  username: root
  password: example
---
apiVersion: v1
kind: Service
metadata:
  name: api-service
  labels:
    department: engineering
spec:
  ports:
    - port: 80
      protocol: TCP
      targetPort: 3000
  selector:
    component: api
    department: engineering
  type: LoadBalancer
```

All resources produced by the root composition (both `api/` and `db/`) include the `department: engineering` label.

## 2) Apply labels scoped to a subdirectory

If you set `commonLabels` in a subdirectory `kustomization.yaml`, the label only applies to the resources listed by that kustomization.

Example: add a label in `api/kustomization.yaml`:

```yaml theme={null}
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
  - api-depl.yaml
  - api-service.yaml

commonLabels:
  feature: api
```

After building:

* Resources under `api/` include `feature: api`.
* Resources under `db/` do NOT include `feature: api` (they still only have any root-level labels, e.g. `department: engineering` if configured).

To give the DB overlay its own label, add in `db/kustomization.yaml`:

```yaml theme={null}
commonLabels:
  feature: db
```

Now DB resources receive `feature: db`. This demonstrates that transformers declared in a kustomization only affect resources declared by that kustomization (and any children it references).

## 3) Set a namespace globally

To assign all generated resources to a specific namespace from the root, add `namespace`:

```yaml theme={null}
resources:
  - api/
  - db/

commonLabels:
  department: engineering

namespace: debugging
```

After `kustomize build k8s`, resources that support namespaces will include:

```yaml theme={null}
metadata:
  namespace: debugging
```

## 4) Name prefix and name suffix

Use `namePrefix` at the root for a global prefix:

```yaml theme={null}
namePrefix: KodeKloud-
```

Include the trailing dash to avoid concatenated names.

Use `nameSuffix` in subdirectory kustomizations to append a suffix only to that overlay's resources.

Example: `api/kustomization.yaml`

```yaml theme={null}
nameSuffix: -web
```

Example: `db/kustomization.yaml`

```yaml theme={null}
nameSuffix: -storage
```

Resulting name transformations:

* API deployment original `api-deployment` -> `KodeKloud-api-deployment-web`
* DB deployment original `db-deployment` -> `KodeKloud-db-deployment-storage`

Note: prefix is applied globally at root; suffixes are applied per subdirectory.

## 5) Add common annotations

To add the same annotation to every generated resource, use `commonAnnotations` at the root:

```yaml theme={null}
commonAnnotations:
  logging: verbose
```

Rebuild to see `logging: verbose` appear under `metadata.annotations` for each resource.

## 6) Image transformer (rewrite container images)

The `images` transformer rewrites image names and tags. Placement controls scope:

* `images:` in the root kustomization affects any resource in the composition that references the image.
* `images:` in a subdirectory affects only resources listed by that subdirectory.

Example: rewrite `mongo` to Postgres only in the DB overlay by adding to `db/kustomization.yaml`:

```yaml theme={null}
images:
  - name: mongo
    newName: postgres
    newTag: "4.2"
```

Always quote `newTag` (e.g. `"4.2"`) so Kustomize parses it as a string. Unquoted numeric tags can cause an error like: "cannot unmarshal number into Go struct field image of type string".

After building, the DB Deployment's container spec will show the image rewritten:

```yaml theme={null}
spec:
  containers:
    - name: mongo
      image: postgres:4.2
      env:
        - name: MONGO_INITDB_ROOT_USERNAME
          valueFrom:
            configMapKeyRef:
              name: KodeKloud-db-credentials-storage
              key: username
        - name: MONGO_INITDB_ROOT_PASSWORD
          valueFrom:
            configMapKeyRef:
              name: KodeKloud-db-credentials-storage
              key: password
```

Note: the container `name: mongo` remains unchanged; only the `image` field is rewritten. If you move the same `images` block to the root `kustomization.yaml`, every resource referencing `mongo` anywhere in the composed output would be rewritten to `postgres:4.2`.

## Quick reference: transformer scope

| Transformer | Typical use | Placement determines scope |
| - | - | - |
| `commonLabels` | Add labels to many resources | Root = global; Subdir = scoped to that overlay |
| `commonAnnotations` | Add annotations globally | Root = global |
| `namespace` | Set target namespace | Root = global |
| `namePrefix` | Apply consistent global prefix | Root (recommended) |
| `nameSuffix` | Distinguish overlay resources | Subdir (applies only to that overlay) |
| `images` | Rewrite image name and/or tag | Root = everywhere; Subdir = overlay-only |

## Summary

* Place `commonLabels`, `commonAnnotations`, `namespace`, and `namePrefix` in the root `kustomization.yaml` to affect the entire composition.
* Place `commonLabels`, `nameSuffix`, `images`, or other overlay-specific transformers in a subdirectory `kustomization.yaml` to limit their effect to that overlay's resources.
* The `images` transformer matches existing image names and rewrites `newName` and `newTag` (use quotes for `newTag`).
* Use `namePrefix` at root for a consistent global prefix and `nameSuffix` in components to distinguish resources by component.

This completes the lesson. A hands-on lab is available to practice these transformers.

## Links and References

* [Kustomize documentation](https://kubectl.docs.kubernetes.io/pages/introduction/kustomize/)
* [Kubernetes Documentation](https://kubernetes.io/docs/)
* [Kustomize examples and best practices](https://github.com/kubernetes-sigs/kustomize)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/031e84b8-bcbc-4f39-94d6-66d93b05bddc/lesson/263d84a1-1c9d-40e7-afa3-9a7457c499cd)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/031e84b8-bcbc-4f39-94d6-66d93b05bddc/lesson/2b58089b-bdb2-49bb-ac98-e1a8799c5526)
