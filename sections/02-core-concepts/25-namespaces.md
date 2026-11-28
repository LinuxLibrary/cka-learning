# Namespaces

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Namespaces/page.md

> Explains Kubernetes namespaces, their purpose, isolation, quotas, DNS and access controls, plus creating and managing namespaces with kubectl and manifests.

This lesson explains Kubernetes namespaces: what they are, when to use them, and how to manage them with kubectl. Namespaces let you partition cluster resources and apply different policies, quotas, and access controls per logical environment (for example, `dev` vs `prod`).

## Analogy

Imagine two boys both named Mark. To tell them apart, you use last names: Mark Smith and Mark Williams. They each live in their own household (the Smiths and the Williams). Inside a household, people use only first names (e.g., the Smith father calls his son “Mark”). To refer to the Mark in the other household or from outside, you use the full name.

In Kubernetes, each household maps to a namespace. Resources within a namespace can refer to each other by simple names; resources outside the namespace must use the full name (namespace-qualified).

## What is a namespace?

Every object you create in this course—Pods, Deployments, Services—lives inside a namespace. If you didn’t specify one, it defaults to the `default` namespace created automatically when the cluster is provisioned.

Kubernetes also creates a few other namespaces by default:

| Namespace | Purpose |
| -: | - |
| `default` | Where user workloads are created if no namespace is specified. |
| `kube-system` | System components (networking, DNS, controllers). Separated to avoid accidental user modification. |
| `kube-public` | Intended for publicly visible cluster information (rarely used). |

For small clusters or experiments you can work in `default`. In larger or production clusters, namespaces are useful for:

* Resource isolation (e.g., `dev`, `staging`, `prod`).
* Applying resource quotas.
* Assigning different policies and RBAC rules per namespace.

You can assign RBAC, NetworkPolicy, and other policies to a namespace so each namespace enforces its own access and networking rules.

![A diagram titled "Namespace – Policies" showing three house-shaped namespaces labeled default, dev, and prod, each containing colorful shape icons. The dev namespace has an attached document icon, implying a policy or configuration applied.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Namespaces/namespace-policies-dev-policy.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=7e026342df69692e28d647ada8f4e2fe)

## Resource quotas

Namespaces let you limit what workloads inside them can consume. A `ResourceQuota` applied to a namespace ensures workloads cannot exceed allocated resources (CPU, memory, pod count, etc.), which helps prevent a noisy tenant from starving other namespaces.

![An infographic titled "Namespace — Resource Limits" showing stacked colored bands for default, prod, and dev namespaces with icons for containers/pods, storage, CPU and nodes. It visually represents resource allocation limits across Kubernetes namespaces.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Namespaces/kubernetes-namespace-resource-limits-infographic.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=9e958ee38fde3f397b855631f06f5b86)

## DNS and cross-namespace Service access

Within a namespace, resources can address other resources by simple names. For example, a Pod in the `default` namespace can reach a Service named `db-service` using only the hostname `db-service`.

![A simple diagram titled "DNS" shows a house-shaped "default" namespace containing three components: a blue circle labeled "web-pod", an orange triangle labeled "db-service", and a purple square labeled "web-deployment".](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Namespaces/dns-defaultns-webpod-dbservice-webdeployment.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=60fcb9de731e1100988f6f1fd08b2297)

To reach a Service in a different namespace, use the full DNS name:

service.namespace.svc.cluster.local

Example connecting from an application:

```python theme={null}
# Connect to a service in the same namespace (default)
mysql.connect("db-service")

# Connect to a service in the dev namespace
mysql.connect("db-service.dev.svc.cluster.local")
```

DNS components:

* `service-name` — the Service name
* `namespace` — the namespace where the Service lives
* `svc` — subdomain used for Services
* `cluster.local` — default cluster domain

Kubernetes creates DNS entries for Services automatically when you create the Service.

## kubectl and namespaces — common operations

By default, kubectl operates against the current namespace (which defaults to `default`). Here are common operations and examples.

### List Pods in the current namespace

```bash theme={null}
$ kubectl get pods
NAME     READY   STATUS    RESTARTS   AGE
pod-1    1/1     Running   0          3d
pod-2    1/1     Running   0          3d
```

### List Pods in a specific namespace

```bash theme={null}
$ kubectl get pods --namespace=kube-system
# or short form
$ kubectl get pods -n kube-system
```

### List resources across all namespaces

```bash theme={null}
$ kubectl get pods --all-namespaces
# or
$ kubectl get pods -A
```

### Common kubectl namespace commands

| Operation | Command |
| -: | - |
| Create namespace | `kubectl create namespace dev` |
| Create from manifest | `kubectl create -f namespace-dev.yml` |
| Set current context's namespace | `kubectl config set-context $(kubectl config current-context) --namespace=dev` |
| Create resource in named namespace (override) | `kubectl create -f resource.yaml --namespace=dev` |
| Include namespace in manifest | add `metadata.namespace: dev` to the resource YAML |

Tip: Set the namespace on your kubectl context if you work primarily in one namespace. This saves you from repeatedly passing `--namespace` or `-n`.

Note about contexts: contexts include cluster and user info. Changing the namespace with `kubectl config set-context` only affects that context.

## Creating resources in a specific namespace

When a manifest omits `metadata.namespace`, the resource is created in the current namespace. You can override this on the command line or include the namespace in the manifest.

Create using the default namespace (current context):

```bash theme={null}
$ kubectl create -f pod-definition.yml
pod/myapp-pod created
```

Create in the `dev` namespace:

```bash theme={null}
$ kubectl create -f pod-definition.yml --namespace=dev
pod/myapp-pod created
```

Include the namespace in the manifest to make it explicit:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: myapp-pod
  namespace: dev
  labels:
    app: myapp
    type: front-end
spec:
  containers:
    - name: nginx-container
      image: nginx
```

## Creating a namespace

Namespace manifest:

```yaml theme={null}
apiVersion: v1
kind: Namespace
metadata:
  name: dev
```

Create from manifest:

```bash theme={null}
$ kubectl create -f namespace-dev.yml
namespace/dev created
```

Or create directly:

```bash theme={null}
$ kubectl create namespace dev
```

## ResourceQuota example

To limit resources inside a namespace, apply a `ResourceQuota` object that sets hard limits for that namespace:

```yaml theme={null}
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
  namespace: dev

spec:
  hard:
    pods: "10"
    requests.cpu: "4"
    requests.memory: "5Gi"
    limits.cpu: "10"
    limits.memory: "10Gi"
```

Apply it:

```bash theme={null}
$ kubectl create -f compute-quota.yaml
resourcequota/compute-quota created
```

Namespaces are NOT a strong security boundary by themselves. To enforce isolation, combine namespaces with RBAC, NetworkPolicies, and Admission Controllers. Resource quotas only limit consumption within a namespace — they do not prevent misconfigured workloads from impacting cluster stability.

## Further reading and references

* [Kubernetes Namespaces](https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/)
* [Kubernetes ResourceQuota documentation](https://kubernetes.io/docs/concepts/policy/resource-quotas/)
* [Kubernetes DNS for Services and Pods](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)

Practice working with namespaces using your cluster or the available coding exercises.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/78403bd0-375d-437b-b764-54fe873c3138)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/3a34f766-e04c-46fa-9902-5962f43b79dd)
