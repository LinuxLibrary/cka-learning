# Lab Role Based Access Controls

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Role-Based-Access-Controls/page.md

> Hands-on lab demonstrating Kubernetes RBAC by inspecting authorization, examining Roles and RoleBindings, and creating namespace Roles and RoleBindings to grant pod and Deployment permissions

This lab walks through inspecting RBAC configuration on a Kubernetes cluster, examining existing `Role` and `RoleBinding` objects, and creating the RBAC resources needed to let a user manage Pods and Deployments within a namespace.

## 1) Inspect authorization modes configured on the cluster

Check the kube-apiserver manifest on the control plane node to confirm which authorization modes are enabled:

```yaml theme={null}
# /etc/kubernetes/manifests/kube-apiserver.yaml (excerpt)
spec:
  containers:
  - command:
    - kube-apiserver
    - --advertise-address=10.48.174.6
    - --allow-privileged=true
    - --authorization-mode=Node,RBAC
    - --client-ca-file=/etc/kubernetes/pki/ca.crt
    - --enable-admission-plugins=NodeRestriction
    - --enable-bootstrap-token-auth=true
    ...
  image: k8s.gcr.io/kube-apiserver:v1.23.0
  imagePullPolicy: IfNotPresent
```

The flag `--authorization-mode=Node,RBAC` indicates the API server is configured to use Node and RBAC authorization.

You can also confirm this by inspecting the running kube-apiserver process on the control plane:

```bash theme={null}
root@controlplane ~# ps aux | grep kube-apiserver
root     3630  0.0  0.1 1118196 316984 ?  Ssl  22:55   2:07 kube-apiserver --advertise-address=10.48.174.6 --allow-privileged=true --authorization-mode=Node,RBAC --client-ca-file=/etc/kubernetes/pki/ca.crt --enable-admission-plugins=NodeRestriction ...
```

Both the manifest and running process confirm that RBAC is enabled on the cluster.

RBAC must be enabled on the API server for `Role`, `ClusterRole`, `RoleBinding`, and `ClusterRoleBinding` objects to be enforced.

***

## 2) How many Roles exist cluster-wide?

List all `Role` objects across namespaces and count them:

```bash theme={null}
kubectl get roles -A --no-headers
```

Sample output (truncated):

```console theme={null}
blue              developer                                          2022-04-17T23:25:04Z
kube-public       kubeadm:bootstrap-signer-clusterinfo               2022-04-17T22:55:12Z
kube-system       kube-proxy                                         2022-04-17T22:55:12Z
...
```

Count the lines:

```bash theme={null}
kubectl get roles -A --no-headers | wc -l
# => 12
```

There are 12 `Role` objects in this cluster example.

***

## 3) What resources does the `kube-proxy` Role in the `kube-system` namespace have access to?

Describe the `kube-proxy` Role:

```bash theme={null}
kubectl describe role kube-proxy -n kube-system
```

Output:

```console theme={null}
Name:        kube-proxy
Labels:      <none>
Annotations: <none>
PolicyRule:
  Resources    Non-Resource URLs  Resource Names   Verbs
  ---------    -----------------  --------------   -----
  configmaps   []                 [kube-proxy]     [get]
```

Interpretation:

* Resources: `configmaps`
* Resource name scoped to: `kube-proxy`
* Allowed verbs: `get`

This Role permits only the `get` verb on the `configmap` named `kube-proxy`. It cannot update or delete that ConfigMap.

***

## 4) Which account is the `kube-proxy` Role bound to?

List RoleBindings in the `kube-system` namespace and inspect the `kube-proxy` binding:

```bash theme={null}
kubectl get rolebindings -n kube-system
kubectl describe rolebinding kube-proxy -n kube-system
```

The `RoleBinding` for `kube-proxy` binds the Role to the following subject:

* Subject: `system:bootstrappers:kubeadm:default-node-token` (group)

That group receives the `kube-proxy` Role permissions.

***

## 5) Is `dev-user` present in kubeconfig?

Inspect the kubeconfig to see whether `dev-user` is configured:

```bash theme={null}
kubectl config view
```

Relevant excerpt:

```yaml theme={null}
users:
- name: dev-user
  user:
    client-certificate-data: REDACTED
    client-key-data: REDACTED
- name: kubernetes-admin
  user:
    client-certificate-data: REDACTED
    client-key-data: REDACTED
```

`dev-user` exists as a user entry in the kubeconfig.

***

## 6) Can `dev-user` list pods in the `default` namespace?

Attempt to list pods as `dev-user`:

```bash theme={null}
kubectl get pods --as=dev-user
```

Response:

```console theme={null}
Error from server (Forbidden): pods is forbidden: User "dev-user" cannot list resource "pods" in API group "" in the namespace "default"
```

`dev-user` does not have permission to list pods in the `default` namespace.

***

## 7) Create Role and RoleBinding so `dev-user` can create, list, and delete pods in the `default` namespace

Create a `Role` granting `list`, `create`, and `delete` on `pods`, and bind it to `dev-user` with a `RoleBinding`.

Create the Role (namespace: `default`):

```bash theme={null}
kubectl create role developer --verb=list,create,delete --resource=pods
```

Describe the Role:

```bash theme={null}
kubectl describe role developer
```

Output:

```console theme={null}
Name:        developer
Labels:      <none>
Annotations: <none>
PolicyRule:
  Resources   Non-Resource URLs   Resource Names   Verbs
  ---------   -----------------   --------------   -----
  pods        []                  []               [list create delete]
```

Create the RoleBinding:

```bash theme={null}
kubectl create rolebinding dev-user-binding --role=developer --user=dev-user
```

Describe the RoleBinding:

```bash theme={null}
kubectl describe rolebinding dev-user-binding
```

Output:

```console theme={null}
Name:        dev-user-binding
Labels:      <none>
Annotations: <none>
Role:
  Kind:  Role
  Name:  developer
Subjects:
  Kind   Name        Namespace
  ----   ----        ---------
  User   dev-user
```

Now `dev-user` can list, create, and delete pods within the `default` namespace.

You can limit a Role to specific object names using `resourceNames`. If you omit `resourceNames`, the rule applies to all objects of that resource type in the namespace.

***

## 8) Investigate why `dev-user` cannot get the `dark-blue-app` pod in namespace `blue`

Attempt to get the pod as `dev-user` in the `blue` namespace:

```bash theme={null}
kubectl --as=dev-user get pod dark-blue-app -n blue
```

Response:

```console theme={null}
Error from server (Forbidden): pods "dark-blue-app" is forbidden: User "dev-user" cannot get resource "pods" in API group "" in the namespace "blue"
```

Check Roles and RoleBindings in the `blue` namespace:

```bash theme={null}
kubectl get roles -n blue
kubectl get rolebindings -n blue
kubectl describe role developer -n blue
```

Output from `describe`:

```console theme={null}
Name:        developer
PolicyRule:
  Resources   Non-Resource URLs   Resource Names   Verbs
  ---------   -----------------   --------------   -----
  pods        []                  [blue-app]       [get watch create delete]
```

Diagnosis:

* The `developer` Role in `blue` scopes Pod permissions to `resourceNames: [blue-app]`.
* That restricts the rule to the single Pod named `blue-app`.
* Access to `dark-blue-app` is denied because it is not listed in `resourceNames`.

Fix options:

* Add `dark-blue-app` to `resourceNames` in the Role, or
* Remove `resourceNames` from the Pod rule to permit the verbs on all Pods in the namespace.

Important note: If you keep `create` with `resourceNames`, the ability to create will only apply when the created object's `metadata.name` matches one of the listed `resourceNames`. To allow creation of arbitrary names, remove `resourceNames`.

Example: edit the Role to permit `dark-blue-app` specifically:

```yaml theme={null}
# kubectl edit role developer -n blue
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: developer
  namespace: blue
rules:
- apiGroups: [""]
  resources:
  - pods
  resourceNames:
  - dark-blue-app
  verbs:
  - get
  - watch
  - create
  - delete
```

After editing, verify as `dev-user`:

```bash theme={null}
kubectl --as=dev-user get pod dark-blue-app -n blue
# => shows pod details (e.g., Running)
```

Adjusting `resourceNames` or removing it resolves the permission error.

Be careful when using `resourceNames`. It enforces fine-grained access, but can unintentionally block operations (including create) if the object name does not match.

***

## 9) Grant `dev-user` permissions to create Deployments in the `blue` namespace

When `dev-user` attempts to create a Deployment in `blue`:

```bash theme={null}
kubectl --as=dev-user create deployment nginx --image=nginx -n blue
```

Response:

```console theme={null}
error: failed to create deployment: deployments.apps is forbidden: User "dev-user" cannot create resource "deployments" in API group "apps" in the namespace "blue"
```

To enable Deployment management, update the `developer` Role in `blue` to include the `deployments` resource in the `apps` API group. Edit the Role and add a rule for `deployments`:

```yaml theme={null}
# kubectl edit role developer -n blue
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: developer
  namespace: blue
rules:
- apiGroups:
  - ""
  resources:
  - pods
  resourceNames:
  - dark-blue-app
  verbs:
  - get
  - watch
  - create
  - delete
- apiGroups:
  - apps
  resources:
  - deployments
  verbs:
  - get
  - watch
  - create
  - delete
```

Note: Use the plural `deployments` under the `apps` API group.

After saving the Role, verify it contains the `deployments` rule:

```bash theme={null}
kubectl describe role developer -n blue
```

You should see:

```console theme={null}
PolicyRule:
  Resources                       Non-Resource URLs  Resource Names      Verbs
  ---------                       -----------------  --------------      -----
  pods                            []                 [dark-blue-app]     [get watch create delete]
  deployments.apps                []                 []                  [get watch create delete]
```

Now try creating the Deployment again as `dev-user`:

```bash theme={null}
kubectl --as=dev-user create deployment nginx --image=nginx -n blue
# => deployment.apps/nginx created
```

`dev-user` can now create Deployments in the `blue` namespace.

***

Summary

| Topic | Key takeaway |
| - | - |
| API server authorization | `--authorization-mode=Node,RBAC` confirms RBAC is enforced. |
| Roles count | Example cluster had 12 `Role` objects. |
| kube-proxy Role | Can only `get` the `configmap` named `kube-proxy`. |
| dev-user initial access | `dev-user` lacked permission to list Pods in `default`. |
| Fixing access | Create a namespaced `Role` and `RoleBinding` to grant `list`, `create`, `delete` on Pods. |
| resourceNames nuance | Using `resourceNames` limits rules to specific object names; omit to allow access to all objects of that resource. |
| Deployments | To manage Deployments, include `deployments` under `apiGroups: ["apps"]` in the Role. |

Links and References

* [Kubernetes RBAC](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)
* [Kubernetes API concepts: Roles and RoleBindings](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#role-and-rolebinding)
* [Kubernetes `kubectl` reference](https://kubernetes.io/docs/reference/kubectl/overview/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/d5dc4b91-9342-4f0d-a043-aba7ccf4dfd0)
