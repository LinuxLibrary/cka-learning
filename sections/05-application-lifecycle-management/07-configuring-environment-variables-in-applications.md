# Configuring Environment Variables in Applications

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Configuring-Environment-Variables-in-Applications/page.md

> Explains how to set environment variables for Kubernetes containers, using literal values and referencing ConfigMaps and Secrets, with examples and best practices

In this lesson you'll learn how to set environment variables for containers running in Kubernetes. We'll compare the familiar Docker runtime approach with the Kubernetes manifest approach, show how to provide literal values, and explain how to reference external sources such as ConfigMaps and Secrets.

![A presentation slide titled "Environment Variables" with a code/HTML icon set against a dark blue curved background on the right. A small "© Copyright KodeKloud" appears in the bottom-left.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Configuring-Environment-Variables-in-Applications/environment-variables-code-icon-slide.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=36ff8e76c05cf80cc0ef7abdd418029d)

Quick comparison — Docker vs Kubernetes:

```bash theme={null}
# Docker: pass an environment variable when starting a container
docker run -e APP_COLOR=pink simple-webapp-color
```

In Kubernetes, environment variables are declared under the container spec using the `env` field. The `env` field is an array where each item is an object containing:

* `name:` — the environment variable name
* either `value:` — a literal string, or `valueFrom:` — reference to an external source

Here is a simple Pod manifest that sets `APP_COLOR` as a literal string using `value`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp-color
spec:
  containers:
  - name: simple-webapp-color
    image: simple-webapp-color
    ports:
    - containerPort: 8080
    env:
    - name: APP_COLOR
      value: "pink"
```

Key structure notes:

* `env` is a list under the container definition.
* Each list item must include `name:` and either `value:` or `valueFrom:`.
* Values provided with `value:` are literal strings that appear in the container's environment.

When not hard-coding values in the manifest, you can reference cluster objects using `valueFrom`. The most common options are:

* `configMapKeyRef` — reads a key from an existing ConfigMap
* `secretKeyRef` — reads a key from an existing Secret

Example: reference a key from a ConfigMap

```yaml theme={null}
env:
- name: APP_COLOR
  valueFrom:
    configMapKeyRef:
      name: my-configmap
      key: app_color
```

Example: reference a key from a Secret

```yaml theme={null}
env:
- name: APP_COLOR
  valueFrom:
    secretKeyRef:
      name: my-secret
      key: app_color
```

Quick reference: env options

| Option | Use case | Example snippet |
| - | - | - |
| Literal value | Simple, non-sensitive strings | `- name: APP_COLOR` `  value: "pink"` |
| ConfigMap reference | Non-sensitive configuration managed separately | `- name: APP_COLOR` `  valueFrom:` `    configMapKeyRef:` `      name: my-configmap` `      key: app_color` |
| Secret reference | Sensitive values (passwords, tokens) | `- name: DB_PASSWORD` `  valueFrom:` `    secretKeyRef:` `      name: my-secret` `      key: db_password` |

When using `configMapKeyRef` or `secretKeyRef`, the referenced ConfigMap or Secret must already exist in the same namespace as the Pod. Use `kubectl create configmap` or `kubectl create secret` (or your CI/CD tooling) to provision these resources before deploying the Pod.

Do not store sensitive data in ConfigMaps. Use Kubernetes Secrets for sensitive information and follow your cluster's secret management best practices (encryption at rest, RBAC, and restricted access).

Additional resources and references:

* [Kubernetes: Configure a Pod to Use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/)
* [Kubernetes: Configure a Pod to Use a Secret](https://kubernetes.io/docs/concepts/configuration/secret/)
* [Kubernetes API Reference: Pod Spec](https://kubernetes.io/docs/reference/generated/kubernetes-api/v1.26/#pod-v1-core)

That's it for this lesson — you now know how to set environment variables in Kubernetes using literal values, ConfigMaps, and Secrets.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/48a369f6-4e52-4199-83e2-c7d522f30251)
