# Lab Solution KubeConfig

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Security/Lab-Solution-KubeConfig/page.md

> Guide to inspecting and managing kubeconfig files, switching contexts, using alternate files, making one default, and troubleshooting client certificate path mismatches that break kubectl authentication.

This guide walks through inspecting kubeconfig files, switching contexts, making a non-default kubeconfig the default, and troubleshooting a client-certificate path mismatch that prevents kubectl from authenticating.

Key concepts covered:

* Default kubeconfig location and format
* Viewing and counting clusters/users/contexts
* Using an alternate kubeconfig without replacing the default
* Making another kubeconfig the default
* Troubleshooting certificate path mismatches and fixing credentials

## Where is the default kubeconfig located?

By default, kubectl reads the kubeconfig from `$HOME/.kube/config`. Confirm your home and the file:

```bash theme={null}
# Show the HOME directory
echo "$HOME"

# List the kube config file
ls -la "$HOME/.kube/config"

# Show the file contents (truncated for readability)
cat "$HOME/.kube/config"
```

A minimal kubeconfig excerpt looks like:

```yaml theme={null}
apiVersion: v1
clusters:
- cluster:
    certificate-authority-data: <BASE64_CA_CERT>
    server: https://controlplane:6443
  name: kubernetes
contexts:
- context:
    cluster: kubernetes
    user: kubernetes-admin
  name: kubernetes-admin@kubernetes
current-context: kubernetes-admin@kubernetes
kind: Config
preferences: {}
users:
- name: kubernetes-admin
  user:
    client-certificate-data: <BASE64_CLIENT_CERT>
    client-key-data: <BASE64_CLIENT_KEY>
```

From this file you can determine:

* Number of clusters defined (here: 1)
* Number of users defined (here: 1)
* Number of contexts defined (here: 1)
* Current context name (here: `kubernetes-admin@kubernetes`)
* Cluster name (here: `kubernetes`)
* User referenced by the current context (here: `kubernetes-admin`)

Note: the `user` field in a context references a user entry in the `users:` section of the file. Context names are metadata (often `user@cluster` by convention).

## Inspecting another kubeconfig: /root/my-kube-config

There is a separate kubeconfig at `/root/my-kube-config` that contains multiple clusters, contexts, and users. Relevant excerpts:

```yaml theme={null}
apiVersion: v1
kind: Config

clusters:
- name: production
  cluster:
    certificate-authority: /etc/kubernetes/pki/ca.crt
    server: https://controlplane:6443
- name: development
  cluster:
    certificate-authority: /etc/kubernetes/pki/ca.crt
    server: https://controlplane:6443
- name: kubernetes-on-aws
  cluster:
    certificate-authority: /etc/kubernetes/pki/ca.crt
    server: https://controlplane:6443
- name: test-cluster-1
  cluster:
    certificate-authority: /etc/kubernetes/pki/ca.crt
    server: https://controlplane:6443

contexts:
- name: test-user@development
  context:
    cluster: development
    user: test-user
- name: aws-user@kubernetes-on-aws
  context:
    cluster: kubernetes-on-aws
    user: aws-user
- name: test-user@production
  context:
    cluster: production
    user: test-user
- name: research
  context:
    cluster: test-cluster-1
    user: dev-user

users:
- name: test-user
  user:
    client-certificate: /etc/kubernetes/pki/users/test-user/test-user.crt
    client-key: /etc/kubernetes/pki/users/test-user/test-user.key
- name: dev-user
  user:
    client-certificate: /etc/kubernetes/pki/users/dev-user/developer-user.crt
    client-key: /etc/kubernetes/pki/users/dev-user/dev-user.key
- name: aws-user
  user:
    client-certificate: /etc/kubernetes/pki/users/aws-user/aws-user.crt
    client-key: /etc/kubernetes/pki/users/aws-user/aws-user.key

current-context: test-user@development
preferences: {}
```

Quick observations:

* Number of clusters: 4
* Number of contexts: 4
* Initial `current-context`: `test-user@development`
* The `research` context maps `test-cluster-1` to user `dev-user`.
* The `dev-user` credential block references `developer-user.crt` and `dev-user.key` — this will be important for troubleshooting since the actual files on disk may differ.
* The `aws-user` entry references `aws-user.crt` for the client certificate.

## Use the `research` context without replacing the default kubeconfig

You can test the `research` context from this alternate kubeconfig without touching your default config by using `--kubeconfig` or setting `KUBECONFIG`. Example:

```bash theme={null}
# Use the research context from my-kube-config
kubectl --kubeconfig=/root/my-kube-config config use-context research

# Verify the current context in that file
kubectl --kubeconfig=/root/my-kube-config config current-context
# Expected output: research
```

Or temporarily set the environment variable for a shell session:

```bash theme={null}
export KUBECONFIG=/root/my-kube-config
kubectl config current-context
```

## Make /root/my-kube-config the default kubeconfig

If you'd like `/root/my-kube-config` to become the default for this user so you no longer need `--kubeconfig`, back up the existing default and move the file into place:

```bash theme={null}
# Backup existing default kubeconfig
cp -a "$HOME/.kube/config" "$HOME/.kube/config.backup"

# Move my-kube-config to be the default kubeconfig
mv /root/my-kube-config "$HOME/.kube/config"
```

Verify:

```bash theme={null}
kubectl config view
kubectl config current-context
# Expected output: research
```

Alternatively, set `KUBECONFIG=/root/my-kube-config` in your environment instead of moving the file.

Always back up your original kubeconfig before replacing it (for example `cp -a ~/.kube/config ~/.kube/config.backup`), so you can restore it if needed.

## Troubleshooting: access fails when using dev-user

With `current-context: research` (which uses `dev-user`) you may see authentication errors when running kubectl:

```bash theme={null}
kubectl get nodes
```

If you get a client certificate error, inspect both the `users:` block in the kubeconfig and the certificate/key files on disk.

Truncated users section from the kubeconfig:

```yaml theme={null}
users:
- name: aws-user
  user:
    client-certificate: /etc/kubernetes/pki/users/aws-user/aws-user.crt
    client-key: /etc/kubernetes/pki/users/aws-user/aws-user.key
- name: dev-user
  user:
    client-certificate: /etc/kubernetes/pki/users/dev-user/developer-user.crt
    client-key: /etc/kubernetes/pki/users/dev-user/dev-user.key
- name: test-user
  user:
    client-certificate: /etc/kubernetes/pki/users/test-user/test-user.crt
    client-key: /etc/kubernetes/pki/users/test-user/test-user.key
```

List the actual certificate files:

```bash theme={null}
ls -la /etc/kubernetes/pki/users
ls -la /etc/kubernetes/pki/users/dev-user/
# Expected output: dev-user.crt  dev-user.csr  dev-user.key
```

Common issue: the kubeconfig references `developer-user.crt` while the directory contains `dev-user.crt`. That path mismatch prevents kubectl from locating the client certificate and authenticating.

## Fix the client-certificate path for dev-user

Use `kubectl config set-credentials` to update the user entry in the kubeconfig to point to the correct certificate and key.

If `/root/my-kube-config` has already been moved to `~/.kube/config` (the default), run:

```bash theme={null}
kubectl config set-credentials dev-user \
  --client-certificate=/etc/kubernetes/pki/users/dev-user/dev-user.crt \
  --client-key=/etc/kubernetes/pki/users/dev-user/dev-user.key
```

If instead you want to modify the original `/root/my-kube-config` without replacing your default, pass `--kubeconfig` (place it immediately after `kubectl`):

```bash theme={null}
kubectl --kubeconfig=/root/my-kube-config config set-credentials dev-user \
  --client-certificate=/etc/kubernetes/pki/users/dev-user/dev-user.crt \
  --client-key=/etc/kubernetes/pki/users/dev-user/dev-user.key
```

After updating, verify the user entry points to the correct files:

```bash theme={null}
# Show only the current context and the credentials that apply
kubectl config view --minify

# Or view the entire config to inspect the users: section
kubectl config view
```

## Verify access

Retry the previously failing command:

```bash theme={null}
kubectl get nodes
# or any other kubectl request
```

If the certificate paths are correct and the certificate is valid for the cluster, kubectl should now succeed.

## Useful commands quick reference

| Task | Command |
| - | - |
| Show default kubeconfig path | `echo "$HOME/.kube/config"` |
| View entire kubeconfig | `kubectl config view` |
| View current context | `kubectl config current-context` |
| Use context from specific file | `kubectl --kubeconfig=/path/to/config config use-context <context-name>` |
| Set credentials | `kubectl config set-credentials <user> --client-certificate=/path/to.crt --client-key=/path/to.key` |
| Temporarily use a kubeconfig | `export KUBECONFIG=/path/to/config` |

## Links and references

* Kubernetes kubeconfig documentation: [https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/](https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/)
* kubectl config commands: [https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#config](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands#config)

## Summary

* Default kubeconfig: `~/.kube/config`.
* Use `--kubeconfig` or `KUBECONFIG` to point kubectl at a non-default kubeconfig file.
* To make another file the default, back up and replace `~/.kube/config`.
* If authentication fails, check the `users:` entries and ensure `client-certificate` and `client-key` paths in the kubeconfig match the files on disk.
* Use `kubectl config set-credentials` to correct credentials entries in the kubeconfig.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/77826599-d456-4cb5-8cbc-b713cc077b45/lesson/679350d3-27a0-442f-a11f-30ec89525764)
