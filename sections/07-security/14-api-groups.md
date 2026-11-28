# API Groups

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/API-Groups/page.md

> Explains Kubernetes API groups, resource paths, discovery, core versus named groups, common resources and verbs, and using kubectl proxy for authenticated API access.

Before we dive into authorization, it helps to understand Kubernetes API groups and how the API server organizes resources.

What is the Kubernetes API? Everything you do with the cluster—whether via `kubectl`, client libraries, or direct `curl` requests—talks to the kube-apiserver. The server exposes resources organized by API group and version.

For example, to check the cluster version you can query the API server directly:

```bash theme={null}
$ curl -k https://kube-master:6443/version
```

```json theme={null}
{
  "major": "1",
  "minor": "33",
  "gitVersion": "v1.33.0",
  "gitCommit": "ddf47ac13c1a9483ea035a79cd7c10005ff21a6d",
  "gitTreeState": "clean",
  "buildDate": "2018-12-03T20:56:12Z",
  "goVersion": "go1.11.2",
  "compiler": "gc",
  "platform": "linux/amd64"
}
```

To list pods via the API, access the `pods` resource under the core API at `GET /api/v1/pods`:

```bash theme={null}
$ curl -k https://kube-master:6443/api/v1/pods
```

```json theme={null}
{
  "kind": "PodList",
  "apiVersion": "v1",
  "metadata": {
    "selfLink": "/api/v1/pods",
    "resourceVersion": "153068"
  },
  "items": [
    {
      "metadata": {
        "name": "nginx-5c7588df-ghsbd",
        "generateName": "nginx-5c7588df-",
        "namespace": "default",
        "creationTimestamp": "2019-03-20T10:57:48Z",
        "labels": {
          "app": "nginx",
          "pod-template-hash": "5c7588df"
        },
        "ownerReferences": [
          {
            "apiVersion": "apps/v1",
            "kind": "ReplicaSet",
            "name": "nginx-5c7588df",
            "uid": "398ce179-4af9-11e9-beb6-020d3114c7a7",
            "controller": true,
            "blockOwnerDeletion": true
          }
        ]
      }
    }
  ]
}
```

These examples show the URL structure used by the API server: core resources are mounted under `api/v1`, while named API groups appear under `apis/<group>/<version>`.

Core (legacy) group vs named API groups

* The core (legacy) group contains built-in primitives such as `namespaces`, `pods`, `services`, `nodes`, `configmaps`, `secrets`, `persistentvolumes`, `persistentvolumeclaims`, `endpoints`, `replicationcontrollers`, `events`, and `bindings`. Core resources are accessed under the path `api/v1`.

![A diagram of the Kubernetes Core API showing /api -> /v1 branching into resource types. It lists resources like namespaces, pods, services, nodes, configmaps, secrets, PV/PVC, endpoints, replication controllers, events and bindings.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Security/API-Groups/kubernetes-core-api-v1-resources-diagram.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=d60f63a639a1f4d7f84b0aaacd5da5dc)

* Named API groups host additional functionality and newer features. They are exposed under `apis/` and typically follow the pattern `apis/<group>/<version>`. Examples include `apps`, `networking.k8s.io`, `storage.k8s.io`, `authentication.k8s.io`, `authorization.k8s.io`, and `certificates.k8s.io`.

Examples:

* `apps` — resources like `deployments`, `replicasets`, `statefulsets`.
* `networking.k8s.io` — resources like `networkpolicies`.
* `certificates.k8s.io` — resources like `certificatesigningrequests`.

Each resource supports operations (also called verbs) such as `list`, `get`, `create`, `delete`, `update`, and `watch`. The Kubernetes API reference lists groups, versions, and supported verbs for each resource: [https://kubernetes.io/docs/reference/](https://kubernetes.io/docs/reference/)

Discovery: Inspect available API groups on a cluster
You can discover which top-level paths and API groups the server advertises (if you have access):

```bash theme={null}
$ curl -k https://localhost:6443
```

```json theme={null}
{
  "paths": [
    "/api",
    "/api/v1",
    "/apis",
    "/apis/",
    "/healthz",
    "/logs",
    "/metrics",
    "/openapi/v2",
    "/swagger-2.0.0.json"
  ]
}
```

To list the named API groups and versions, query `/apis` (e.g., `GET /apis`), which returns the groups and versions supported by the cluster.

Unauthenticated access and the `kubectl proxy` convenience
If you call the API server without credentials, most endpoints will be forbidden. For example:

```bash theme={null}
$ curl -k https://localhost:6443
```

```json theme={null}
{
  "kind": "Status",
  "apiVersion": "v1",
  "metadata": {},
  "status": "Failure",
  "message": "forbidden: User \"system:anonymous\" cannot get path \"/\"",
  "reason": "Forbidden",
  "details": {},
  "code": 403
}
```

If you need to query the API from your workstation without manually supplying client certificates, use `kubectl proxy`. `kubectl proxy` runs a local HTTP proxy and forwards requests to the API server using the credentials in your kubeconfig.

Start a local `kubectl` proxy:

```bash theme={null}
$ kubectl proxy
Starting to serve on 127.0.0.1:8001
```

Now you can access the API via the proxy without specifying certificates:

```bash theme={null}
$ curl http://localhost:8001
```

```json theme={null}
{
  "paths": [
    "/api",
    "/api/v1",
    "/apis",
    "/apis/",
    "/healthz",
    "/logs",
    "/metrics",
    "/openapi/v2",
    "/swagger-2.0.0.json"
  ]
}
```

A short terminology clarification

* `kube-proxy` is a cluster-level component that programs networking rules on nodes to enable Service \<-> Pod connectivity.
* `kubectl proxy` is a client-side tool that exposes the API server to your local machine using your kubeconfig credentials.

API groups — quick reference table

| API Area | Purpose | Example resources / endpoints |
| - | - | - |
| Core (legacy) | Basic cluster primitives | `api/v1` — `pods`, `services`, `nodes`, `configmaps`, `secrets`, `persistentvolumes`, `persistentvolumeclaims` |
| apps | Controller-style resources | `apis/apps/v1` — `deployments`, `replicasets`, `statefulsets` |
| networking.k8s.io | Networking primitives | `apis/networking.k8s.io/v1` — `networkpolicies` |
| certificates.k8s.io | Certificate management | `apis/certificates.k8s.io/v1` — `certificatesigningrequests` |
| authorization.k8s.io | Authorization APIs | `apis/authorization.k8s.io/v1` — SubjectAccessReview |

Key takeaways

* The kube-apiserver serves resources organized by group and version: core resources under `api/v1`, named API groups under `apis/<group>/<version>`.
* Named API groups are how Kubernetes adds functionality and newer APIs (e.g., `apps`, `networking.k8s.io`, `storage.k8s.io`).
* Each resource exposes standard verbs (get, list, create, delete, update, watch); authorization is evaluated against these verbs and resources.
* Use `kubectl proxy` for convenient, authenticated access to the API server from your workstation.

![A dark-themed diagram titled "Key Takeaways" illustrating Kubernetes API structure and groups (e.g., /apis, /apps, /networking.k8s.io, /certificates.k8s.io). It also shows resources like /deployments, /replicasets, /statefulsets and common verbs such as list, get, create, delete, update and watch.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Security/API-Groups/kubernetes-api-groups-resources-verbs-diagram.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=c34a71e249aeca72e0c7c60186161bbb)

Authorization builds on this model: policies allow or deny users based on API group, resource, and verb. For detailed API documentation, see the Kubernetes API reference: [https://kubernetes.io/docs/reference/](https://kubernetes.io/docs/reference/) and the general docs: [https://kubernetes.io/docs/](https://kubernetes.io/docs/).

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/2de396dd-91d1-46d2-a957-15409134c41b)
