# Customizing chart parameters

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Customizing-chart-parameters/page.md

> Guide to customizing Helm chart parameters using chart defaults, --set, custom values files, and local edits, covering precedence, examples, and secret handling best practices.

Let’s look at how to customize Helm chart parameters when installing a chart. You can use the chart's built-in defaults from `values.yaml`, override single values from the command line, supply one or more custom values files, or edit the chart locally before installing.

![A dark presentation slide with the title "Customizing Chart Parameters" on the left and a large HELM logo displayed on the right.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Helm-Basics-2025-Updates/Customizing-chart-parameters/customizing-chart-parameters-helm-slide.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=d46ff60d7cc32cb360b6058c42b04053)

Where do the default values come from?

* Charts expose configurable fields in their `values.yaml`. The chart templates read those values and inject them into the rendered Kubernetes manifests.
* For example, the WordPress chart exposes fields such as `wordpressUsername`, `wordpressEmail`, and `wordpressBlogName` in `values.yaml`. The deployment template then uses those values to populate environment variables in the pod spec.

Example `values.yaml` fragment:

```yaml theme={null}
# values.yaml
wordpressUsername: user
wordpressPassword: ""
existingSecret: ""
wordpressEmail: user@example.com
wordpressFirstName: ""
wordpressBlogName: "User's Blog!"
```

Example snippet from the chart template (e.g., `deployment.yaml`) that uses those values:

```yaml theme={null}
apiVersion: {{ include "apiVersion" . }}
kind: Deployment
metadata:
  name: {{ include "common.names.fullname" . }}
  namespace: {{ .Release.Namespace | quote }}
  labels: {{- include "common.labels.standard" . | nindent 4 }}
spec:
  selector:
    matchLabels: {{- include "common.labels.matchLabels" . }}
  replicas: {{ .Values.replicaCount }}
  template:
    spec:
      containers:
        - name: wordpress
          image: {{ template "wordpress.image" . }}
          env:
            - name: WORDPRESS_DATABASE_NAME
              value: {{ include "wordpress.databaseName" . | quote }}
            - name: WORDPRESS_DATABASE_USER
              value: {{ include "wordpress.databaseUser" . | quote }}
            - name: WORDPRESS_USERNAME
              value: {{ .Values.wordpressUsername | quote }}
            - name: WORDPRESS_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: {{ include "wordpress.secretName" . }}
                  key: wordpress-password
            - name: WORDPRESS_BLOG_NAME
              value: {{ .Values.wordpressBlogName | quote }}
```

How Helm merges values (precedence)

* Helm takes the chart’s `values.yaml` as defaults.
* Values from files passed with `--values` (or `-f`) override those defaults.
* Explicit values passed with `--set` or `--set-file` have the highest precedence and override values from files and the chart.

Best practice: Use a custom values file for multiple or repeatable changes and reserve `--set` for a few quick overrides. Keep secrets in Kubernetes `Secret` objects or use `--set-file` to avoid exposing secrets on the command line.

Overriding values with --set

* Use `--set` to override individual keys from the command line. This is handy for quick one-off changes.

Example:

```bash theme={null}
helm install my-release bitnami/wordpress \
  --set wordpressBlogName="Helm Tutorials" \
  --set wordpressEmail="john@example.com"
```

Notes and common pitfalls with `--set`:

* Quoting is important for values with spaces or special characters.
* For nested keys use dot notation (e.g., `--set persistence.enabled=true`).
* Complex values or long lists are easier to manage in a values file.

Warning: Avoid placing sensitive secrets directly on the command line with `--set` (they may be stored in shell history). Prefer Kubernetes Secrets, `--set-file`, or protected values files.

Using a custom values file

* When you need to override many values or keep a reproducible configuration, create a custom values file and pass it with `--values` (or `-f`).

Create `custom-values.yaml`:

```yaml theme={null}
# custom-values.yaml
wordpressBlogName: "Helm Tutorials"
wordpressEmail: "john@example.com"
```

Install using the custom values file:

```bash theme={null}
helm install my-release bitnami/wordpress --values custom-values.yaml
```

You can pass multiple `-f` files; files passed later have higher precedence than earlier ones.

Editing the chart's values.yaml locally

* If you want to inspect or modify the entire chart locally, pull and untar the chart, edit `values.yaml`, and install from the local directory.

Commands:

```bash theme={null}
# Download the chart archive
helm pull bitnami/wordpress

# Or download and extract in one step
helm pull bitnami/wordpress --untar

# You should now have a 'wordpress' directory
ls wordpress

# Install using the local chart directory
helm install my-release ./wordpress
```

When installing from the local directory, Helm uses the `values.yaml` in that directory unless you override it with `--values` or `--set`.

Quick comparison of methods

| Method | Use case | Example |
| - | - | - |
| Chart defaults | Accept default behavior from `values.yaml` | `helm install my-release bitnami/wordpress` |
| CLI overrides | Quick single or few changes | `--set wordpressBlogName="Name"` |
| Custom values file | Multiple, repeatable, or version-controlled changes | `--values custom-values.yaml` |
| Edit chart locally | Inspect/modify chart files before install | `helm pull --untar bitnami/wordpress && helm install my-release ./wordpress` |

Links and references

* [Helm Documentation](https://helm.sh/docs/)
* [Chart best practices and values](https://helm.sh/docs/chart_best_practices/)
* [Bitnami WordPress Helm chart (example)](https://artifacthub.io/packages/helm/bitnami/wordpress)

That covers the standard ways to customize chart parameters when installing Helm charts.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/10e2ec05-06e0-4d72-ae09-4f0505e5573a)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/10d7440b-907c-46da-ac5c-d833e7022375/lesson/0f8530fe-a11e-4aa6-bbef-954eca42312d)
