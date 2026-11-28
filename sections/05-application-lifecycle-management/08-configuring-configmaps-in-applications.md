# Configuring ConfigMaps in Applications

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Application-Lifecycle-Management/Configuring-ConfigMaps-in-Applications/page.md

> Managing non sensitive application configuration in Kubernetes using ConfigMaps to centralize key value data and inject it into Pods via environment variables or mounted files

In this lesson we'll cover how to manage non-sensitive configuration data in Kubernetes using ConfigMaps. ConfigMaps let you extract environment variables and small configuration files out of Pod manifests and manage them centrally as key-value pairs. You can then inject them into Pods as environment variables or files.

What you'll learn:

* How to create ConfigMaps (imperative and declarative)
* How to inject ConfigMaps into Pods (envFrom, single env var, or mounted as files)
* How to inspect ConfigMaps and best practices

***

Why use ConfigMaps?

* Centralize configuration so many Pods can reuse the same values.
* Keep Pod manifests focused on application runtime rather than configuration.
* Separate code and configuration to simplify updates and rollouts.

ConfigMaps are not a replacement for Secrets. Do not store passwords, tokens, or other sensitive data in ConfigMaps.

***

Quick example: Pod with inline environment variable (before extracting to a ConfigMap)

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
        value: blue
```

As your deployment scale grows, embedding config values directly in Pod manifests becomes hard to manage. Move those key-value pairs into a ConfigMap to centralize updates.

***

Creating ConfigMaps: two approaches

| Approach | When to use | Example command / file |
| -: | - | - |
| Imperative (`kubectl`) | Quick one-off config or from scripts/CI pipelines | `kubectl create configmap app-config --from-literal=APP_COLOR=blue` |
| Declarative (YAML) | Source-controlled, reviewable configuration | `kubectl apply -f configmap.yaml` (see example below) |

Imperative examples

Create a ConfigMap from literals:

```bash theme={null}
kubectl create configmap app-config \
  --from-literal=APP_COLOR=blue \
  --from-literal=APP_MODE=prod
```

Create from a file (key defaults to filename):

```bash theme={null}
kubectl create configmap app-config --from-file=config.properties
```

Declarative example

File: `configmap.yaml`

```yaml theme={null}
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  APP_COLOR: "blue"
  APP_MODE: "prod"
```

Apply it:

```bash theme={null}
kubectl apply -f configmap.yaml
```

Name your ConfigMaps descriptively (for example: `app-config`, `mysql-config`, `redis-config`) — you will reference these names when injecting them into Pods.

***

View ConfigMaps

List ConfigMaps:

```bash theme={null}
kubectl get configmaps
```

Example output:

```text theme={null}
NAME        DATA   AGE
app-config  2      30s
```

Describe a ConfigMap to inspect keys and values:

```bash theme={null}
kubectl describe configmap app-config
```

Abridged output:

```text theme={null}
Name:         app-config
Namespace:    default
Labels:       <none>
Annotations:  <none>

Data
====
APP_COLOR:
----
blue
APP_MODE:
----
prod
Events:       <none>
```

***

Injecting ConfigMaps into Pods

Common methods to provide ConfigMap data to containers:

1. envFrom — inject all keys as environment variables
2. valueFrom (`configMapKeyRef`) — inject a single key as an environment variable
3. Volume mount — expose keys as files inside the container

Method 1: Inject all keys as environment variables (envFrom)

File: `pod-envfrom.yaml`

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
    envFrom:
      - configMapRef:
          name: app-config
```

Apply:

```bash theme={null}
kubectl apply -f pod-envfrom.yaml
```

Result: The container receives `APP_COLOR=blue` and `APP_MODE=prod` as environment variables.

Method 2: Inject a single environment variable from a ConfigMap key (valueFrom)

Use this when you only need specific keys as environment variables.

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp-single-env
spec:
  containers:
  - name: simple-webapp
    image: simple-webapp-color
    env:
      - name: APP_COLOR
        valueFrom:
          configMapKeyRef:
            name: app-config
            key: APP_COLOR
```

Method 3: Mount ConfigMap data as files (volumes)

Mount a ConfigMap into a path inside the container. Each ConfigMap key becomes a file with the key name, and its value becomes file contents.

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: simple-webapp-config-volume
spec:
  containers:
  - name: simple-webapp
    image: simple-webapp-color
    volumeMounts:
      - name: app-config-volume
        mountPath: /etc/app-config
  volumes:
    - name: app-config-volume
      configMap:
        name: app-config
```

Inside the container:

* `/etc/app-config/APP_COLOR` contains `blue`
* `/etc/app-config/APP_MODE` contains `prod`

Pick the injection method based on your app’s needs:

* envFrom — convenient when many keys map directly to environment variables
* valueFrom — precise control for individual variables
* Volume mount — when the app expects config files or you need to provide structured files

Table: Injection method summary

| Method | Use case | Result inside Pod |
| - | - | - |
| `envFrom` + `configMapRef` | Provide all keys as environment variables | Every key becomes an env var |
| `env` + `valueFrom` (`configMapKeyRef`) | Single key exposure as env var | One env var from a specific key |
| `configMap` volume | Apps that read files | Each key becomes a file at mount path |

***

Best practices and tips

* Do not store secrets (passwords, tokens) in ConfigMaps — use Kubernetes Secrets instead.
* Use declarative YAML files for ConfigMaps when you want auditability and GitOps workflows.
* Prefer descriptive ConfigMap names tied to their consumer or service.
* When updating a ConfigMap that a Pod uses as environment variables, you must recreate or restart the Pod to pick up env changes. Volume-mounted ConfigMap updates are reflected automatically in many cases, but behavior can depend on the application and how it reads files.

***

Summary

* ConfigMaps store non-sensitive configuration as key/value pairs.
* Create them imperatively with `kubectl create configmap` (`--from-literal`, `--from-file`) or declaratively with a YAML manifest.
* Inject them into Pods using:
  * `envFrom` (all keys as env vars),
  * `env` + `valueFrom` (`configMapKeyRef`) for a single key, or
  * mount as files using a `configMap` volume.
* Use Secrets for sensitive data.

Practice: create a ConfigMap, inspect it with `kubectl describe`, and try each injection method to see how your application reads configuration.

Links and references

* Kubernetes ConfigMap documentation: [https://kubernetes.io/docs/concepts/configuration/configmap/](https://kubernetes.io/docs/concepts/configuration/configmap/)
* kubectl cheat sheet: [https://kubernetes.io/docs/reference/kubectl/cheatsheet/](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/693933c5-abf5-4242-bd40-6bc6deefcfac)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/2ddcf79b-abb0-4aeb-ad0c-3d54c7b4fc64/lesson/10eca8cd-5c55-4dbf-83a5-4a67a46de080)
