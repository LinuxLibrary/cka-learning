# Lab Solution Cluster Roles

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-Cluster-Roles/page.md

> Guide to inspecting and creating Kubernetes cluster-scoped RBAC ClusterRoles and ClusterRoleBindings to grant a user node and storage access and verify permissions

This lesson shows how to inspect cluster-scoped RBAC objects (ClusterRoles and ClusterRoleBindings) and how to create ClusterRoles and ClusterRoleBindings to grant a user (michelle) access to node and storage resources. You'll learn how to determine API groups for resources, create fine-grained cluster roles, bind them to a user, and verify access.

***

## Inspect existing ClusterRoles

Count all ClusterRoles in the cluster:

```bash theme={null}
kubectl get clusterroles --no-headers | wc -l
# Output:
# 69
```

View a short excerpt of the ClusterRoles present:

```bash theme={null}
kubectl get clusterroles
# NAME                                            CREATED AT
# cluster-admin                                   2022-04-18T00:01:23Z
# system:discovery                                2022-04-18T00:01:23Z
# system:monitoring                               2022-04-18T00:01:23Z
# system:basic-user                                2022-04-18T00:01:23Z
# system:public-info-viewer                        2022-04-18T00:01:23Z
# ... (many system and controller roles) ...
# view                                            2022-04-18T00:01:23Z
# edit                                            2022-04-18T00:01:23Z
# admin                                           2022-04-18T00:01:23Z
# traefik                                         2022-04-18T00:02:54Z
```

Note that ClusterRoles are cluster-scoped (not namespaced) and can grant permissions across the entire cluster.

ClusterRoles and ClusterRoleBindings are cluster-scoped resources. Use `kubectl get clusterroles` and `kubectl get clusterrolebindings` to list them and `kubectl describe` to inspect specific objects.

A quick reference table for common ClusterRoles:

| ClusterRole | Purpose |
| - | - |
| `cluster-admin` | Full cluster access (all resources, all verbs) |
| `view` | Read-only access to most resources |
| `edit` | Read/write access to namespaced resources (not cluster-scoped resources) |
| `admin` | Administrative access within a namespace |

***

## Inspect ClusterRoleBindings

Count ClusterRoleBindings:

```bash theme={null}
kubectl get clusterrolebindings --no-headers | wc -l
# Output:
# 54
```

Find ClusterRoleBindings that reference the `cluster-admin` role:

```bash theme={null}
kubectl get clusterrolebindings | grep cluster-admin
# Output:
# cluster-admin                             ClusterRole/cluster-admin
# helm-kube-system-traefik                  ClusterRole/cluster-admin
# helm-kube-system-traefik-crd              ClusterRole/cluster-admin
```

Describe the `cluster-admin` ClusterRoleBinding to see its subjects:

```bash theme={null}
kubectl describe clusterrolebinding cluster-admin
# Name:         cluster-admin
# Labels:       kubernetes.io/bootstrapping=rbac-defaults
# Annotations:  rbac.authorization.kubernetes.io/autoupdate: true
# Role:
#   Kind:       ClusterRole
#   Name:       cluster-admin
# Subjects:
#   Kind   Name           Namespace
#   ----   ----           --------
#   Group  system:masters
```

This shows the `cluster-admin` ClusterRole is bound to the `system:masters` group, granting full privileges to that group.

Be careful when binding `cluster-admin`. It grants unrestricted cluster access. Prefer creating minimal ClusterRoles for users that only need specific cluster-scoped permissions.

***

## What permissions does the `cluster-admin` ClusterRole grant?

Describe the `cluster-admin` ClusterRole to inspect its policy rules:

```bash theme={null}
kubectl describe clusterrole cluster-admin
# Name:                            cluster-admin
# Labels:                          kubernetes.io/bootstrapping=rbac-defaults
# Annotations:                     rbac.authorization.kubernetes.io/autoupdate: true
# PolicyRule:
#   Resources   Non-Resource URLs   Resource Names   Verbs
#   ---------   -----------------   ---------------  -----
#   *.*         []                  []               [*]
#   [*]         [*]                 []               [*]
```

This indicates `cluster-admin` grants all verbs (`*`) for all resources and non-resource URLs across the cluster.

***

## Grant node access to user "michelle"

Michelle needs read access to nodes (to inspect and monitor them). First, confirm Michelle does not currently have node-listing permission:

```bash theme={null}
kubectl get nodes --as michelle
# Error from server (Forbidden): nodes is forbidden: User "michelle" cannot list resource "nodes" in API group "" at the cluster scope
```

Create a minimal ClusterRole that allows `get`, `list`, and `watch` on nodes, and bind it to Michelle.

Create the ClusterRole:

```bash theme={null}
kubectl create clusterrole michelle-role --verb=get,list,watch --resource=nodes
# clusterrole.rbac.authorization.k8s.io/michelle-role created
```

Create the ClusterRoleBinding to attach the role to the user `michelle`:

```bash theme={null}
kubectl create clusterrolebinding michelle-role-binding --clusterrole=michelle-role --user=michelle
# clusterrolebinding.rbac.authorization.k8s.io/michelle-role-binding created
```

Verify the ClusterRole:

```bash theme={null}
kubectl describe clusterrole michelle-role
# Name:        michelle-role
# Labels:      <none>
# Annotations: <none>
# PolicyRule:
#   Resources   Non-Resource URLs   Resource Names   Verbs
#   ---------   ------------------  --------------   -----
#   nodes       []                  []               [get list watch]
```

Verify the ClusterRoleBinding:

```bash theme={null}
kubectl describe clusterrolebinding michelle-role-binding
# Name:        michelle-role-binding
# Labels:      <none>
# Annotations: <none>
# Role:
#   Kind:  ClusterRole
#   Name:  michelle-role
# Subjects:
#   Kind  Name      Namespace
#   ----  ----      ---------
#   User  michelle
```

Test the access as Michelle:

```bash theme={null}
kubectl get nodes --as michelle
# NAME           STATUS   ROLES                 AGE   VERSION
# controlplane   Ready    control-plane,master  16m   v1.23.3+k3s1
```

Michelle can now list and inspect nodes.

***

## Grant storage-related access to Michelle

Michelle needs access to storage resources: `PersistentVolumes` and `StorageClasses`. First, confirm the resource names and API groups using `kubectl api-resources`:

```bash theme={null}
kubectl api-resources
# NAME                              SHORTNAMES   APIVERSION                NAMESPACED   KIND
# persistentvolumes                 pv           v1                        false        PersistentVolume
# persistentvolumeclaims            pvc          v1                        true         PersistentVolumeClaim
# storageclasses                    sc           storage.k8s.io/v1         false        StorageClass
# ...
# clusterroles                      clusterroles                      rbac.authorization.k8s.io/v1  false  ClusterRole
# clusterrolebindings               clusterrolebindings               rbac.authorization.k8s.io/v1  false  ClusterRoleBinding
```

Create a ClusterRole that permits `list`, `create`, `get`, and `watch` on `persistentvolumes` and `storageclasses`:

```bash theme={null}
kubectl create clusterrole storage-admin --resource=persistentvolumes,storageclasses --verb=list,create,get,watch
# clusterrole.rbac.authorization.k8s.io/storage-admin created
```

Inspect the created ClusterRole in YAML to confirm apiGroups and rules:

```bash theme={null}
kubectl get clusterrole storage-admin -o yaml
# apiVersion: rbac.authorization.k8s.io/v1
# kind: ClusterRole
# metadata:
#   creationTimestamp: "2022-04-18T00:20:48Z"
#   name: storage-admin
#   resourceVersion: "921"
#   uid: e0ee52a7-b32c-4a42-b8b7-a783b040cd4e
# rules:
# - apiGroups:
#   - ""
#   resources:
#   - persistentvolumes
#   verbs:
#   - list
#   - create
#   - get
#   - watch
# - apiGroups:
#   - storage.k8s.io
#   resources:
#   - storageclasses
#   verbs:
#   - list
#   - create
#   - get
#   - watch
```

Bind the `storage-admin` ClusterRole to Michelle:

```bash theme={null}
kubectl create clusterrolebinding michelle-storage-binding --clusterrole=storage-admin --user=michelle
# clusterrolebinding.rbac.authorization.k8s.io/michelle-storage-binding created
```

Test as Michelle to list StorageClasses:

```bash theme={null}
kubectl get storageclasses --as michelle
# NAME                 PROVISIONER                RECLAIMPOLICY   VOLUMEBINDINGMODE
# local-path           rancher.io/local-path      Delete          WaitForFirstConsumer
# standard (example)   k8s.io/no-provisioner      Retain          Immediate
```

Michelle can now access the specified storage resources (`PersistentVolume` and `StorageClass`) per the permissions granted.

***

## Summary

* ClusterRoles and ClusterRoleBindings are cluster-scoped and control access across the entire cluster.
* Use minimal, purpose-specific ClusterRoles instead of broad roles like `cluster-admin` when possible.
* You can grant a non-privileged user access to specific cluster-scoped resources by creating a ClusterRole and binding it with a ClusterRoleBinding.
* Always verify permissions by attempting actions using `--as <user>`.

## Links and references

* [Kubernetes RBAC Concepts](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)
* [kubectl reference](https://kubernetes.io/docs/reference/kubectl/overview/)
* [API Resource discovery (`kubectl api-resources`)](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#api-resources)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/cee9fef5-f409-40d3-949f-91efa928cb5b)
