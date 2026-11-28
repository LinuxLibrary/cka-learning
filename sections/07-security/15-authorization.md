# Authorization

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Authorization/page.md

> Describes Kubernetes authorization methods and how to configure API server modes including RBAC, ABAC, Node authorizer, webhook, and AlwaysAllow or AlwaysDeny for access control.

We've already covered authentication — how a human or a machine proves identity to the cluster. Authorization answers the next question: once an actor is authenticated, what are they allowed to do?

Why enforce authorization in a cluster? As a cluster administrator you can view and modify most cluster objects (pods, nodes, deployments), change configuration (storage, networking), and manage infrastructure. When additional people or systems (developers, testers, CI/CD such as [Jenkins](https://learn.kodekloud.com/user/courses/jenkins), monitoring tools, etc.) need access, you typically want to restrict privileges so that each actor gets only the permissions required for their role.

Typical authorization goals:

* Developers can deploy and manage applications, but should not modify cluster networking or add/remove nodes.
* Monitoring and CI systems should receive the minimum permissions needed to operate.
* Namespace isolation: restrict users to resources in specific namespaces.

Kubernetes supports multiple authorization mechanisms. This guide briefly covers each one and shows how the API server evaluates authorization decisions.

Authorization determines what an authenticated user or service account may do. In production clusters, prefer fine-grained controls (RBAC + Webhook) over global permissive modes.

## Authorization mechanisms overview

* Node Authorizer
* Attribute-Based Access Control (ABAC)
* Role-Based Access Control (RBAC) — recommended for most clusters
* Webhook authorization (external policy enforcement)
* AlwaysAllow / AlwaysDeny (for testing/bootstrap only)

## Node Authorizer

The kube-apiserver handles requests from both external clients and in-cluster components such as kubelets. Kubelets contact the API server to read information (services, endpoints, pods) and to report node status. Requests originating from kubelets are evaluated by the Node Authorizer.

When kubelets authenticate with TLS client certificates they typically present usernames prefixed with `system:node:` and belong to the `system:nodes` group. The Node Authorizer grants only the specific, limited permissions kubelets need to manage node-level resources. This authorizer applies exclusively to node-originated requests.

![A diagram titled "Node Authorizer" showing a user icon sending requests to two components labeled "kube-api" and "kubelet," with an image of a node certificate at the right. It visually represents node authentication/authorization in a Kubernetes cluster.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Security/Authorization/kubernetes-node-authorizer-authentication.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=de449a8f67c270bf4297901d72aa5f3b)

## Attribute-Based Access Control (ABAC)

ABAC uses policy files (typically JSON) that associate attributes (user, group, namespace, resource, etc.) with allowed actions. You supply this JSON policy file to the API server, which evaluates entries to determine whether a request is permitted.

ABAC is straightforward to start with, but it becomes harder to maintain at scale because policy changes require editing the file and restarting the API server.

Example ABAC policy entries (newline-separated JSON objects):

```json theme={null}
{"kind": "Policy", "spec": {"user": "dev-user", "namespace": "*", "resource": "pods", "apiGroup": "*"}}
{"kind": "Policy", "spec": {"user": "dev-user-2", "namespace": "*", "resource": "pods", "apiGroup": "*"}}
{"kind": "Policy", "spec": {"group": "dev-users", "namespace": "*", "resource": "pods", "apiGroup": "*"}}
{"kind": "Policy", "spec": {"user": "security-1", "namespace": "*", "resource": "csr", "apiGroup": "*"}}
```

## Role-Based Access Control (RBAC)

RBAC is the recommended and most scalable approach for most clusters. Instead of granting permissions directly to users, you define Roles (namespace-scoped) or ClusterRoles (cluster-scoped) that list allowed actions, then bind users, groups, or service accounts to those roles using RoleBindings or ClusterRoleBindings.

Advantages of RBAC:

* Centralized, declarative permission management
* Easy to change permissions by editing roles (bindings automatically inherit changes)
* Works well with CI/CD and service-account-based automation

RBAC is a broad topic; refer to the official docs for detailed examples and best practices.

## Webhook Authorization

Webhook authorization lets the API server delegate decisions to an external service. The API server posts details of the request to the configured webhook and enforces the allow/deny response returned by that service.

A common webhook-based policy engine is Open Policy Agent (OPA), which evaluates fine-grained policies and returns decisions to the API server. Webhook mode is useful when you want centralized policy management outside the cluster or when policies are complex and dynamic.

![A slide titled "Webhook" showing a user icon sending a request (arrow) to a kube-api server, with the Open Policy Agent (helmet logo) shown to the right.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Security/Authorization/webhook-user-kube-apiserver-opa.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=0ed606dfa1a0a56b9b76519f7031b8ea)

## AlwaysAllow and AlwaysDeny

Kubernetes also supports two simple, built-in modes:

* AlwaysAllow — permits all requests (no authorization enforcement).
* AlwaysDeny — rejects all requests.

These modes can be useful during testing or initial bootstrapping but are unsafe for production environments.

AlwaysAllow is insecure for production clusters — it permits any authenticated user to perform any action.

![A dark slide titled "Authorization Mode" showing six rounded boxes labeled Node, ABAC, RBAC, Webhook, AlwaysAllow, and AlwaysDeny. It visually lists different authorization modes.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Security/Authorization/authorization-modes-node-abac-rbac-webhook.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=7dfdd08b7b2a2e51e155e0c2da4cc6c3)

## Choosing an authorization strategy

Below is a quick comparison of the common modes to help choose the right approach:

| Mode | Scope / Use case | Notes |
| - | - | - |
| Node | Node-to-API-server requests | Automatically handles kubelet node scoping and permissions. |
| ABAC | Simple attribute policies | Easy to start, hard to scale; requires API server restart on changes. |
| RBAC | Recommended for most clusters | Fine-grained, declarative, supports Role/ClusterRole and Bindings. |
| Webhook | External policy engines like OPA | Centralized or custom policy decisions outside API server. |
| AlwaysAllow / AlwaysDeny | Testing / bootstrapping | Not suitable for production (use `AlwaysAllow` only for isolated testing). |

## How the API server evaluates multiple authorizers

Authorization modes are configured on the kube-apiserver using the `--authorization-mode` option. If unspecified, the default is `AlwaysAllow`.

The API server accepts a comma-separated list of modes. When multiple modes are configured, they are evaluated in the listed order. Each authorizer returns one of:

* Allow — the request is permitted and evaluation stops.
* Deny — the request is rejected immediately.
* No opinion — evaluation continues to the next authorizer.

Example ordering: `--authorization-mode=Node,RBAC,Webhook`

* Requests from kubelets are normally handled by the Node authorizer first.
* If Node has no opinion, RBAC is evaluated.
* If RBAC has no opinion, the Webhook authorizer is queried.
* As soon as an authorizer returns Allow or Deny, evaluation stops and that decision applies.

This ordering and short-circuiting behavior is important when combining authorizer types.

## Example: configure authorization modes in kube-apiserver

A typical systemd ExecStart fragment for kube-apiserver (note the `--authorization-mode` flag). The default shown below uses `AlwaysAllow` (insecure for production):

```bash theme={null}
$ ExecStart=/usr/local/bin/kube-apiserver \
  --advertise-address=${INTERNAL_IP} \
  --allow-privileged=true \
  --apiserver-count=3 \
  --authorization-mode=AlwaysAllow \
  --bind-address=0.0.0.0 \
  --enable-swagger-ui=true \
  --etcd-cafile=/var/lib/kubernetes/ca.pem \
  --etcd-certfile=/var/lib/kubernetes/apiserver-etcd-client.crt \
  --etcd-keyfile=/var/lib/kubernetes/apiserver-etcd-client.key \
  --etcd-servers=https://127.0.0.1:2379 \
  --event-ttl=1h \
  --kubelet-certificate-authority=/var/lib/kubernetes/ca.pem \
  --kubelet-client-certificate=/var/lib/kubernetes/apiserver-kubelet-client.crt \
  --kubelet-client-key=/var/lib/kubernetes/apiserver-kubelet-client.key \
  --service-node-port-range=30000-32767 \
  --client-ca-file=/var/lib/kubernetes/ca.pem \
  --tls-cert-file=/var/lib/kubernetes/apiserver.crt \
  --tls-private-key-file=/var/lib/kubernetes/apiserver.key \
  --v=2
```

To use Node, RBAC and Webhook instead, update the flag accordingly:

```bash theme={null}
$ ExecStart=/usr/local/bin/kube-apiserver \
  --authorization-mode=Node,RBAC,Webhook \
  --advertise-address=${INTERNAL_IP} \
  --bind-address=0.0.0.0
```

After changing the `--authorization-mode` value, restart the kube-apiserver process (or its systemd unit) so the new configuration takes effect.

## Further reading and references

* [Kubernetes Authorization Concepts](https://kubernetes.io/docs/reference/access-authn-authz/authorization/)
* [Role-Based Access Control (RBAC) in Kubernetes](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)
* [Open Policy Agent (OPA) + Kubernetes](https://www.openpolicyagent.org/docs/latest/kubernetes-introduction/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/07ad19e2-0f1d-477b-8a15-ade674a14761)
