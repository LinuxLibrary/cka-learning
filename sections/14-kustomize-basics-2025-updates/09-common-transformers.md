# Common Transformers

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/Common-Transformers/page.md

> Explains how to use Kustomize common transformers to apply consistent labels, annotations, namespaces, and name prefixes or suffixes across multiple Kubernetes manifests.

In this lesson we'll learn how to use Kustomize to apply consistent modifications across multiple Kubernetes manifests using common transformers. Kustomize includes several built-in common transformers (and supports custom transformers), which let you centrally configure changes such as labels, annotations, namespaces, or name prefixes/suffixes for all resources referenced by a `kustomization.yaml`.

Problem statement: imagine you have multiple resource files (for example, a Deployment and a Service) and you need to apply the same metadata or naming convention to all of them (for example, add an `org: KodeKloud` label to every resource, or append `-dev` to every resource name). Editing each manifest by hand is error-prone and does not scale.

Example original manifests:

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-deployment
spec:
  replicas: 1
  selector:
    matchLabels:
      component: api
  template:
    metadata:
      labels:
        component: api
    spec:
      containers:
        - name: nginx
          image: nginx
---
apiVersion: v1
kind: Service
metadata:
  name: db-service
spec:
  selector:
    component: db-depl
  ports:
    - protocol: "TCP"
      port: 27017
      targetPort: 27017
  type: LoadBalancer
```

Manually editing each file to add labels, annotations, namespaces, or to modify names is tedious. Kustomize common transformers let you configure these consistently from a single `kustomization.yaml` so that every resource referenced by that kustomization receives the same transformations.

Here is the desired output after applying common transformers (what Kustomize will emit):

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-deployment-dev
  labels:
    org: KodeKloud
spec:
  replicas: 1
  selector:
    matchLabels:
      component: api
      org: KodeKloud
  template:
    metadata:
      labels:
        component: api
        org: KodeKloud
    spec:
      containers:
        - name: nginx
          image: nginx
---
apiVersion: v1
kind: Service
metadata:
  labels:
    org: KodeKloud
  name: db-service-dev
spec:
  selector:
    component: db-depl
  ports:
    - protocol: "TCP"
      port: 27017
      targetPort: 27017
  type: LoadBalancer
```

This is exactly what common transformers are for — applying common labels, name prefixes/suffixes, namespaces, or annotations to all resources referenced by a kustomization.

Below is a quick reference table of common transformers and their purpose.

| Transformer | Purpose | Example usage |
| - | - | - |
| `commonLabels` | Add one or more labels to all resources and to pod templates | `commonLabels:\n  org: KodeKloud` |
| `namePrefix` / `nameSuffix` | Add a prefix and/or suffix to every resource name | `namePrefix: KodeKloud-`\n`nameSuffix: -dev` |
| `namespace` | Assign a namespace to all referenced resources | `namespace: lab` |
| `commonAnnotations` | Add one or more annotations to all resources | `commonAnnotations:\n  branch: master` |

![A slide titled "Common Transformations" listing four Kubernetes resource transformations: commonLabel, namePrefix/Suffix, Namespace, and commonAnnotations. Each bullet briefly explains it adds a label, a name prefix/suffix, a common namespace, or an annotation to all resources.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Kustomize-Basics-2025-Updates/Common-Transformers/kubernetes-transformations-label-prefix-namespace-annotations.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=7c51185144400cacae282eee5ecc248d)

When you run `kustomize build` (or `kubectl apply -k`) from a directory containing a `kustomization.yaml`, the common transformers in that file are applied to the set of resources referenced by that kustomization.

Below are concise examples showing how to configure each common transformer in a `kustomization.yaml`. Use these snippets directly in the directory that contains the referenced resource files (for example `deployment.yaml`, `service.yaml`).

1. commonLabels

kustomization.yaml:

```yaml theme={null}
resources:
  - deployment.yaml
  - service.yaml

commonLabels:
  org: KodeKloud
```

This will merge `org: KodeKloud` into each resource's `metadata.labels` and into pod template labels where applicable (for example, `Deployment.template.metadata.labels`).

2. namespace

If you want to ensure all resources are assigned to the same namespace, set the `namespace` field in the kustomization:

kustomization.yaml:

```yaml theme={null}
resources:
  - service.yaml

namespace: lab
```

After transformation, each resource will have `metadata.namespace: lab`. Note that Kustomize will not create a Namespace object for you unless you include a Namespace manifest explicitly.

3. namePrefix and nameSuffix

To add a prefix and/or suffix to every resource name:

kustomization.yaml:

```yaml theme={null}
resources:
  - service.yaml

namePrefix: KodeKloud-
nameSuffix: -dev
```

Given a resource defined with `metadata.name: api-service`, the resulting name after kustomize will be `KodeKloud-api-service-dev`.

4. commonAnnotations

To add the same annotation to every resource:

kustomization.yaml:

```yaml theme={null}
resources:
  - service.yaml
  - deployment.yaml

commonAnnotations:
  branch: master
```

After transformation, each resource will have `metadata.annotations.branch: master`.

Putting them together

You can include multiple common transformers in a single `kustomization.yaml`. For example:

kustomization.yaml:

```yaml theme={null}
resources:
  - deployment.yaml
  - service.yaml

namespace: lab
namePrefix: KodeKloud-
nameSuffix: -dev
commonLabels:
  org: KodeKloud
commonAnnotations:
  branch: master
```

Running `kustomize build` (or `kubectl apply -k .`) in that directory will emit the resources with the namespace, prefixed/suffixed names, labels, and annotations applied consistently across all referenced resources.

Keep in mind: transformers defined in a `kustomization.yaml` only affect the resources referenced by that kustomization. Use overlays, separate kustomizations, or different kustomization directories if you need environment-specific transformations.

Further reading and references

* Kustomize documentation: [https://kubectl.docs.kubernetes.io/references/kustomize/](https://kubectl.docs.kubernetes.io/references/kustomize/)
* kubectl apply -k: [https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#apply](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#apply)
* Kubernetes concepts: [https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/](https://kubernetes.io/docs/concepts/overview/what-is-kubernetes/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/031e84b8-bcbc-4f39-94d6-66d93b05bddc/lesson/f5d9be8b-990f-40eb-bfc2-6594c0cb8a3b)
