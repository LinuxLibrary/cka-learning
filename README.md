# CKA Learning Notes

Notes mirrored from the KodeKloud [Certified Kubernetes Administrator (CKA)](https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA) course documentation: 200 lessons across 16 sections.

Each lesson lives in `sections/<section>/` and links back to its original page.

## Sections

| # | Section | Lessons |
| - | --- | - |
| 01 | [Introduction](#section-01-introduction) | 2 |
| 02 | [Core Concepts](#section-02-core-concepts) | 31 |
| 03 | [Scheduling](#section-03-scheduling) | 25 |
| 04 | [Logging & Monitoring](#section-04-logging-monitoring) | 5 |
| 05 | [Application Lifecycle Management](#section-05-application-lifecycle-management) | 19 |
| 06 | [Cluster Maintenance](#section-06-cluster-maintenance) | 8 |
| 07 | [Security](#section-07-security) | 32 |
| 08 | [Storage](#section-08-storage) | 11 |
| 09 | [Networking](#section-09-networking) | 21 |
| 10 | [Design and Install a Kubernetes Cluster](#section-10-design-and-install-a-kubernetes-cluster) | 4 |
| 11 | [Install "Kubernetes the kubeadm way"](#section-11-install-kubernetes-the-kubeadm-way) | 4 |
| 12 | [Troubleshooting](#section-12-troubleshooting) | 8 |
| 13 | [Helm Basics (2025 Updates)](#section-13-helm-basics-2025-updates) | 8 |
| 14 | [Kustomize Basics (2025 Updates)](#section-14-kustomize-basics-2025-updates) | 17 |
| 15 | [Other Topics](#section-15-other-topics) | 1 |
| 16 | [Mock Exams](#section-16-mock-exams) | 4 |

## Lessons

<a id="section-01-introduction"></a>

### 01. Introduction

- [Course Introduction](sections/01-introduction/01-course-introduction.md) — A hands-on Certified Kubernetes Administrator course with labs, cluster building, troubleshooting, and exam-focused training to prepare engineers for real-world Kubernetes operations and certification.
- [Certification](sections/01-introduction/02-certification.md) — Guide to the Certified Kubernetes Administrator exam, its importance, format, preparation strategies, resources, and practical study plan for passing the hands-on certification

<a id="section-02-core-concepts"></a>

### 02. Core Concepts

- [Core Concepts Section Introduction](sections/02-core-concepts/01-core-concepts-section-introduction.md) — Overview of core Kubernetes concepts covering cluster architecture, API primitives like Pods and Deployments, and Services with basic networking and kubectl usage.
- [Cluster Architecture](sections/02-core-concepts/02-cluster-architecture.md) — High-level overview of Kubernetes cluster architecture, explaining control plane and worker node components, their roles, interactions, and key components like etcd, kube-apiserver, scheduler, kubelet.
- [Docker vs ContainerD](sections/02-core-concepts/03-docker-vs-containerd.md) — Summarizes Docker versus containerd history, CRI and dockershim changes, and compares CLIs ctr, nerdctl, and crictl with usage recommendations for Kubernetes
- [A Note on Docker Deprecation](sections/02-core-concepts/04-a-note-on-docker-deprecation.md) — Clarifies Kubernetes dockershim deprecation versus Docker product, explains OCI image compatibility and recommends containerd, CRI-O and nerdctl alternatives.
- [etcd for Beginners](sections/02-core-concepts/05-etcd-for-beginners.md) — Introduction to etcd, explaining key value stores, basic usage with etcdctl, quick local setup, and pointers to advanced topics like clustering, Raft, and production operation.
- [etcd in Kubernetes](sections/02-core-concepts/06-etcd-in-kubernetes.md) — Explains etcd's role as Kubernetes primary datastore, deployment options, inspection with etcdctl, and importance of high availability, security, and backups.
- [Kube API Server](sections/02-core-concepts/07-kube-api-server.md) — Overview of the Kubernetes kube-apiserver, its role in control plane operations, authentication, authorization, admission, etcd persistence, configuration flags, and operational troubleshooting
- [Kube Controller Manager](sections/02-core-concepts/08-kube-controller-manager.md) — Explains the kube-controller-manager which runs Kubernetes controllers that monitor cluster state, reconcile desired state, configurable via flags, and can run as static pods or systemd services.
- [Kube Scheduler](sections/02-core-concepts/09-kube-scheduler.md) — Explains Kubernetes kube-scheduler role and workflow for selecting nodes for Pods, including filtering and scoring, binding decisions, customization, and deployment on control plane.
- [Kubelet](sections/02-core-concepts/10-kubelet.md) — Overview of the kubelet, the Kubernetes node agent that manages pods, interacts with container runtimes, registers nodes, and covers installation, configuration, flags, and TLS bootstrapping.
- [Kube Proxy](sections/02-core-concepts/11-kube-proxy.md) — Explains kube-proxy, the node agent that implements Kubernetes Service IP routing across nodes using iptables IPVS or eBPF and manages Service endpoints and proxy configuration.
- [Pods](sections/02-core-concepts/12-pods.md) — Explains Kubernetes pods, their role as the smallest deployable unit, single versus multi-container pods, shared networking and storage, lifecycle, scaling, and basic kubectl pod commands.
- [Pods With YAML](sections/02-core-concepts/13-pods-with-yaml.md) — Guide to writing and applying Kubernetes Pod YAML manifests, explaining top level fields, a minimal example, common pitfalls, inspection commands, and best practices.
- [Demo Pods With YAML](sections/02-core-concepts/14-demo-pods-with-yaml.md) — Guide showing how to write and apply a Kubernetes Pod YAML manifest, inspect Pod status and troubleshoot common states using kubectl
- [Practice Test Introduction](sections/02-core-concepts/15-practice-test-introduction.md) — Guide to using Kubernetes practice test labs, covering interface, terminal tasks, question types, editors, session behavior, hints, and exam-focused tips.
- [Lab Solution Pods optional](sections/02-core-concepts/16-lab-solution-pods-optional.md) — Guide walking through kubectl pod operations including listing, inspecting, creating, troubleshooting image pull errors, and fixing pod container images in a Kubernetes lab.
- [ReplicaSets](sections/02-core-concepts/17-replicasets.md) — Explains Kubernetes ReplicationController and ReplicaSet concepts, differences, creation, selectors, scaling, and best practices for ensuring desired pod replica counts.
- [Lab Solution ReplicaSets optional](sections/02-core-concepts/18-lab-solution-replicasets-optional.md) — Guide to troubleshooting Kubernetes ReplicaSets, checking pods, fixing image and selector errors, creating and updating ReplicaSets, and demonstrating scaling and recovery.
- [Deployments](sections/02-core-concepts/19-deployments.md) — Overview of Kubernetes Deployments managing ReplicaSets and Pods, enabling declarative scaling, rolling updates, rollbacks, and pause resume via Deployment manifests and kubectl commands
- [Lab Solution Deploymentoptional](sections/02-core-concepts/20-lab-solution-deploymentoptional.md) — Lab teaching Kubernetes Deployments, ReplicaSets, and Pods; inspecting resources, troubleshooting image pull failures, and creating deployments from manifests and kubectl
- [Services](sections/02-core-concepts/21-services.md) — Explains Kubernetes Services providing stable network endpoints, NodePort ClusterIP and LoadBalancer types, port mappings, and how services enable reliable external and internal access to Pods
- [Services Cluster IP](sections/02-core-concepts/22-services-cluster-ip.md) — Explains Kubernetes ClusterIP Services that provide stable in-cluster IPs and DNS names to load-balance traffic to pod groups, with manifests and kube-proxy routing details.
- [Services Loadbalancer](sections/02-core-concepts/23-services-loadbalancer.md) — Explains Kubernetes LoadBalancer Services, how they provide a single external IP on cloud providers, contrasts with NodePort, and alternatives for bare metal like MetalLB or reverse proxies.
- [Lab Solution Services optional](sections/02-core-concepts/24-lab-solution-services-optional.md) — Walkthrough solution for a Kubernetes Services lab explaining how to inspect Services, interpret key fields, and create a NodePort Service to expose a Deployment
- [Namespaces](sections/02-core-concepts/25-namespaces.md) — Explains Kubernetes namespaces, their purpose, isolation, quotas, DNS and access controls, plus creating and managing namespaces with kubectl and manifests.
- [Solution Namespaces optional](sections/02-core-concepts/26-solution-namespaces-optional.md) — Explains Kubernetes namespaces, listing and counting resources, and creating plus verifying a Pod in a specified namespace
- [Imperative vs Declarative](sections/02-core-concepts/27-imperative-vs-declarative.md) — Comparison of imperative and declarative approaches for managing infrastructure and Kubernetes objects, highlighting workflows, kubectl commands, manifests, and when to use each
- [Kubectl Explain Command](sections/02-core-concepts/28-kubectl-explain-command.md) — How to use kubectl explain to inspect Kubernetes resource types, fields, and schemas from the API server, including dot notation and recursive field listing.
- [Lab Solution Imperative Commands optional](sections/02-core-concepts/29-lab-solution-imperative-commands-optional.md) — Hands-on lab teaching imperative kubectl commands to create and expose Pods, Deployments, Services and Namespaces for quick Kubernetes resource management.
- [Kubectl Apply Command](sections/02-core-concepts/30-kubectl-apply-command.md) — Explains kubectl apply three-way merge using local, live, and last-applied configurations to compute patches and avoid accidental overwrites when managing Kubernetes resources
- [A Quick Reminder](sections/02-core-concepts/31-a-quick-reminder.md) — Reminder to follow the course's curated labs and exercises first to build foundational skills, avoid setup pitfalls, then create custom local environments after completing core lessons.

<a id="section-03-scheduling"></a>

### 03. Scheduling

- [Scheduling Section Introduction](sections/03-scheduling/01-scheduling-section-introduction.md) — Overview of Kubernetes scheduling concepts and hands-on techniques to control Pod placement across clusters.
- [Manual Scheduling](sections/03-scheduling/02-manual-scheduling.md) — Explains how to manually schedule Kubernetes Pods by setting nodeName during creation or creating a Binding, covering use cases, commands, RBAC and best practices.
- [Lab Solution Manual Scheduling optional](sections/03-scheduling/03-lab-solution-manual-scheduling-optional.md) — Guidance for manually scheduling a Kubernetes Pod when kube-scheduler is unavailable by adding spec.nodeName, recreating the Pod, and verifying it runs on the chosen node.
- [Labels and Selectors](sections/03-scheduling/04-labels-and-selectors.md) — Explains Kubernetes labels and selectors for organizing and filtering resources, shows examples with Pods ReplicaSets and Services and covers best practices and annotation differences.
- [Lab Solution Labels and Selectors](sections/03-scheduling/05-lab-solution-labels-and-selectors.md) — Hands-on lab teaching Kubernetes labels and selectors, counting and combining selectors, filtering objects, and fixing ReplicaSet selector versus pod template label mismatches.
- [Taints and Tolerations](sections/03-scheduling/06-taints-and-tolerations.md) — Explains Kubernetes taints and tolerations for controlling which pods can be scheduled on which nodes, including effects, commands, and pod toleration examples.
- [Lab Solution Taints and Toleration Optional](sections/03-scheduling/07-lab-solution-taints-and-toleration-optional.md) — Explains Kubernetes taints and tolerations with a hands on lab adding taints, creating tolerating pods, and removing master taint to control pod scheduling.
- [Node Selectors](sections/03-scheduling/08-node-selectors.md) — Explains Kubernetes node selectors for scheduling Pods onto labeled nodes, how to label nodes, usage and limitations, and when to use node affinity or pod affinity instead.
- [Node Affinity](sections/03-scheduling/09-node-affinity.md) — Explains Kubernetes node affinity, showing operators, required and preferred scheduling rules, examples, weights, and best practices for controlling which nodes Pods are scheduled onto.
- [Lab Solution Node Affinity Optional](sections/03-scheduling/10-lab-solution-node-affinity-optional.md) — Tutorial on using Kubernetes node labels and nodeAffinity to pin pods to specific nodes, covering labeling, Deployments, affinity YAML, and verification commands.
- [Taints and Tolerations vs Node Affinity](sections/03-scheduling/11-taints-and-tolerations-vs-node-affinity.md) — Explains combining Kubernetes taints and tolerations with node affinity to ensure pods are scheduled on specific nodes and prevent unwanted pods from using them.
- [Resource Requirements](sections/03-scheduling/12-resource-requirements.md) — Explains Kubernetes resource requests, limits, units, scheduler behavior, defaults, and namespace controls using LimitRange and ResourceQuota to ensure predictable CPU and memory usage.
- [Lab Solution Resource Limits](sections/03-scheduling/13-lab-solution-resource-limits.md) — A Kubernetes lab on inspecting and fixing pod resource requests and limits, diagnosing an OOMKilled memory issue, and recreating pods with corrected CPU and memory settings
- [DaemonSets](sections/03-scheduling/14-daemonsets.md) — Explains Kubernetes DaemonSets, their purpose, common use cases, manifests, commands, and scheduling behavior
- [Lab Solution DaemonSets optional](sections/03-scheduling/15-lab-solution-daemonsets-optional.md) — Overview of Kubernetes DaemonSets, how to inspect them in a cluster, and how to deploy a fluentd DaemonSet for node logging with example manifest and guidance
- [Static Pods](sections/03-scheduling/16-static-pods.md) — Explains Kubernetes static pods, how the kubelet manages local manifest lifecycles, configuring manifest paths, inspecting mirror pods, and contrasts static pods with DaemonSets.
- [Lab Solution Static Pods Optional](sections/03-scheduling/17-lab-solution-static-pods-optional.md) — Practical lab walkthrough for Kubernetes static pods covering identification, ownership inspection, kubelet manifest path, creating, updating, and permanently removing static pods by deleting their manifests.
- [Priority Classes](sections/03-scheduling/18-priority-classes.md) — Explains Kubernetes PriorityClass objects for assigning pod priorities, scheduling order, and preemption behavior, including creation, fields like value and globalDefault, and best practices.
- [Multiple Schedulers](sections/03-scheduling/19-multiple-schedulers.md) — How to run and deploy multiple Kubernetes schedulers, configure custom schedulerName, enable leader election for HA, and manage deployments, RBAC, and troubleshooting
- [Lab Solution Multiple Scheduler](sections/03-scheduling/20-lab-solution-multiple-scheduler.md) — Adding a second kube-scheduler to an existing Kubernetes cluster and using it to schedule pods via a custom schedulerName
- [Configuring Scheduler Profiles](sections/03-scheduling/21-configuring-scheduler-profiles.md) — Explains Kubernetes scheduler profiles, scheduling pipeline, extension points and plugins, and how to configure multi profile kube scheduler to customize Pod placement
- [2025 Updates Admission Controllers](sections/03-scheduling/22-2025-updates-admission-controllers.md) — Explains Kubernetes admission controllers, their place in the API request lifecycle, common use cases, built-in controllers, and how to list enable or disable them on the API server
- [2025 Updates Lab Solution Admission Controllers](sections/03-scheduling/23-2025-updates-lab-solution-admission-controllers.md) — Solutions and step-by-step commands for lab questions on Kubernetes admission controllers, inspecting and configuring kube-apiserver static pod flags to enable or disable plugins
- [2025 Updates Validating and Mutating Admission Controllers](sections/03-scheduling/24-2025-updates-validating-and-mutating-admission-controllers.md) — Explains Kubernetes admission controllers, differences between validating and mutating webhooks, AdmissionReview protocol, and steps to deploy and register webhook servers with TLS and configurations
- [2025 Updates Lab Solution Validating and Mutating Admission Controllers](sections/03-scheduling/25-2025-updates-lab-solution-validating-and-mutating-admission-controllers.md) — Hands-on lab demonstrating Kubernetes mutating and validating admission controllers, including webhook deployment, TLS secret creation, webhook configuration, invocation order, and testing Pod admission behaviors.

<a id="section-04-logging-monitoring"></a>

### 04. Logging & Monitoring

- [Logging and Monitoring Section Introduction](sections/04-logging-monitoring/01-logging-and-monitoring-section-introduction.md) — Overview of Kubernetes logging, monitoring, metrics, centralized log aggregation, dashboards, alerting, and hands on troubleshooting
- [Monitoring Cluster Components](sections/04-logging-monitoring/02-monitoring-cluster-components.md) — Guide to Kubernetes monitoring covering metrics to track, tools like Metrics Server and Prometheus, how metrics are produced, deploying Metrics Server, and querying live metrics with kubectl top
- [Lab Solution Monitor Cluster Components](sections/04-logging-monitoring/03-lab-solution-monitor-cluster-components.md) — Guide to deploy Metrics Server in a Kubernetes lab and use kubectl top to monitor node and pod CPU and memory usage
- [Managing Application Logs](sections/04-logging-monitoring/04-managing-application-logs.md) — Describes container logging best practices, using Docker and kubectl to view and tail logs, handling multi container Pods, and deploying log collectors for aggregation and analysis
- [Lab Solution Logging Optional](sections/04-logging-monitoring/05-lab-solution-logging-optional.md) — Guide to inspecting and troubleshooting Kubernetes Pod application logs with kubectl, handling single and multi container Pods and identifying root causes from log output.

<a id="section-05-application-lifecycle-management"></a>

### 05. Application Lifecycle Management

- [Application Lifecycle Management Section Introduction](sections/05-application-lifecycle-management/01-application-lifecycle-management-section-introduction.md) — Overview of Kubernetes application lifecycle management covering rolling updates, configuration with ConfigMaps and Secrets, scaling strategies including HPA, and self‑healing via probes and Deployments
- [Rolling Updates and Rollbacks](sections/05-application-lifecycle-management/02-rolling-updates-and-rollbacks.md) — Kubernetes Deployment rollouts, revisions, update strategies, checking progress and history, inspecting details, and performing updates and rollbacks using kubectl commands.
- [Lab Solution Rolling update](sections/05-application-lifecycle-management/03-lab-solution-rolling-update.md) — Demonstrates Kubernetes Deployment update strategies comparing RollingUpdate and Recreate, using kubectl set image and observing traffic and downtime during updates
- [Commands and Arguments in Docker](sections/05-application-lifecycle-management/04-commands-and-arguments-in-docker.md) — Explains how Docker CMD and ENTRYPOINT determine container main process, override behaviors, exec versus shell forms, and best practices for signal handling and defaults.
- [Commands and Arguments in Kubernetes](sections/05-application-lifecycle-management/05-commands-and-arguments-in-kubernetes.md) — Explains how Dockerfile ENTRYPOINT and CMD map to Kubernetes Pod manifest command and args and how to override container startup behavior.
- [Lab Solution Commands and Arguments Optional](sections/05-application-lifecycle-management/06-lab-solution-commands-and-arguments-optional.md) — Explains Kubernetes Pod commands and args, creating and fixing sleep Pods, immutable field updates, YAML quoting errors, and how Docker ENTRYPOINT and CMD map to Kubernetes command and args
- [Configuring Environment Variables in Applications](sections/05-application-lifecycle-management/07-configuring-environment-variables-in-applications.md) — Explains how to set environment variables for Kubernetes containers, using literal values and referencing ConfigMaps and Secrets, with examples and best practices
- [Configuring ConfigMaps in Applications](sections/05-application-lifecycle-management/08-configuring-configmaps-in-applications.md) — Managing non sensitive application configuration in Kubernetes using ConfigMaps to centralize key value data and inject it into Pods via environment variables or mounted files
- [Lab Solution Env Variables Optional](sections/05-application-lifecycle-management/09-lab-solution-env-variables-optional.md) — Kubernetes lab demonstrating inspecting and modifying Pod environment variables, changing app color, creating and consuming a ConfigMap, and recreating a Pod to update immutable fields.
- [Secrets](sections/05-application-lifecycle-management/10-secrets.md) — Guide to storing and managing sensitive Kubernetes data using Secrets, base64 encoding, creation methods, injection into pods, and security best practices like RBAC and encryption at rest.
- [Lab Solution Secrets Optional](sections/05-application-lifecycle-management/11-lab-solution-secrets-optional.md) — Step-by-step Kubernetes Secrets lab showing creating, inspecting, and injecting Secrets into a Pod to securely provide database credentials and remediation tips
- [Demo Encrypting Secret Data at Rest](sections/05-application-lifecycle-management/12-demo-encrypting-secret-data-at-rest.md) — Guide to enable and verify Kubernetes Secrets encryption at rest on a kubeadm single node control plane, configuring the API server, EncryptionConfiguration, and re-encrypting existing secrets.
- [Multi Container Pods](sections/05-application-lifecycle-management/13-multi-container-pods.md) — Describes Kubernetes multi-container Pods, when to use them, shared lifecycle network and storage, sidecar ambassador patterns, and YAML examples.
- [Multi Container Pods Design Patterns](sections/05-application-lifecycle-management/14-multi-container-pods-design-patterns.md) — Overview of Kubernetes multi-container Pod design patterns including co-located containers, initContainers, and sidecars, their behaviors, use cases, and example manifests.
- [Lab Solution Init Containers Optional](sections/05-application-lifecycle-management/15-lab-solution-init-containers-optional.md) — Hands-on lab demonstrating Kubernetes init containers, including identifying and inspecting pods and logs, adding init containers, and debugging and fixing failing init containers.
- [Introduction to Autoscaling 2025 Updates](sections/05-application-lifecycle-management/16-introduction-to-autoscaling-2025-updates.md) — Exam-focused overview of Kubernetes autoscaling covering HPA, VPA, Cluster Autoscaler, and manual versus automated scaling for CKA preparation
- [Horizontal Pod Autoscaler HPA 2025 Updates](sections/05-application-lifecycle-management/17-horizontal-pod-autoscaler-hpa-2025-updates.md) — Guide to Kubernetes Horizontal Pod Autoscaler explaining how it works, example configurations, metrics sources and setup, and imperative and declarative usage for automatic pod scaling
- [In place Resize of Pods 2025 Updates](sections/05-application-lifecycle-management/18-in-place-resize-of-pods-2025-updates.md) — Explanation of Kubernetes in-place Pod resizing enabling CPU and memory updates without recreating Pods, how to configure it, and its feature gate and practical limitations.
- [Vertical Pod Autoscaling VPA 2025 Updates](sections/05-application-lifecycle-management/19-vertical-pod-autoscaling-vpa-2025-updates.md) — Guide to Kubernetes Vertical Pod Autoscaler covering installation, components, update modes, recommendations, manifests, and when to use or combine it with the Horizontal Pod Autoscaler

<a id="section-06-cluster-maintenance"></a>

### 06. Cluster Maintenance

- [Cluster Maintenance Section Introduction](sections/06-cluster-maintenance/01-cluster-maintenance-section-introduction.md) — Guidance and procedures for maintaining, upgrading, and backing up Kubernetes clusters including node draining, control plane and kubelet upgrades, backups, and disaster recovery best practices.
- [OS Upgrades](sections/06-cluster-maintenance/02-os-upgrades.md) — Safely perform Kubernetes node maintenance and OS upgrades using cordon, drain, and uncordon while managing taints, tolerations, evictions, and PodDisruptionBudgets
- [Lab Solution OS Upgrades optional](sections/06-cluster-maintenance/03-lab-solution-os-upgrades-optional.md) — Guide to Kubernetes node maintenance covering kubectl drain, cordon, handling DaemonSet and unmanaged pods, redeploying workloads under controllers, and best practices for safe upgrades.
- [Kubernetes Releases](sections/06-cluster-maintenance/04-kubernetes-releases.md) — Explains Kubernetes release management, semantic versioning, release cadence, pre release stages, release artifacts, component compatibility, and where to find release notes and downloads.
- [Cluster Upgrade Introduction](sections/06-cluster-maintenance/05-cluster-upgrade-introduction.md) — Guide to safely upgrading kubeadm Kubernetes clusters, covering control plane and node upgrade steps, version skew rules, rolling node strategies, and backup and preflight checks.
- [Demo Cluster Upgrade](sections/06-cluster-maintenance/06-demo-cluster-upgrade.md) — Demo walkthrough for upgrading a kubeadm Kubernetes cluster from v1.28 to v1.29, including package repository updates, kubeadm and kubelet upgrades, node drains, and best practices.
- [Lab Solution Cluster Upgrade Process](sections/06-cluster-maintenance/07-lab-solution-cluster-upgrade-process.md) — Guide for performing a rolling kubeadm upgrade from Kubernetes v1.19 to v1.20 while keeping workloads available on a two node control plane and worker lab cluster
- [Backup and Restore Methods](sections/06-cluster-maintenance/08-backup-and-restore-methods.md) — Guide to Kubernetes backup and restore covering resource manifest export, etcd snapshots, persistent volume backups, restore steps, tool recommendations and best practices for disaster recovery

<a id="section-07-security"></a>

### 07. Security

- [Security Section Introduction](sections/07-security/01-security-section-introduction.md) — Overview of Kubernetes security covering authentication, RBAC authorization, TLS certificates, image security, security contexts, and network policies with hands-on troubleshooting
- [Kubernetes Security Primitives](sections/07-security/02-kubernetes-security-primitives.md) — Overview of Kubernetes security primitives covering host hardening, API server authentication and RBAC authorization, TLS/mTLS for components, and NetworkPolicy best practices.
- [Authentication](sections/07-security/03-authentication.md) — Explains Kubernetes kube-apiserver authentication methods, differentiating human and service identities, covering static tokens, client certificates, and external identity provider integrations with operational tips.
- [TLS Introduction](sections/07-security/04-tls-introduction.md) — Practical guide to TLS certificates in Kubernetes covering generation, inspection, configuration, and troubleshooting of X.509 certificates, private keys, and CA trust for cluster components.
- [TLS Basics](sections/07-security/05-tls-basics.md) — Overview of TLS fundamentals including certificates, asymmetric and symmetric encryption, trust chains, CAs, SSH and HTTPS key exchange, CSRs, PKI, and private key security.
- [TLS in Kubernetes](sections/07-security/06-tls-in-kubernetes.md) — Overview of TLS certificate roles, management, and usage to secure communication between Kubernetes components including CA, server and client certificates, naming, and rotation practices.
- [TLS in Kubernetes Certificate Creation](sections/07-security/07-tls-in-kubernetes-certificate-creation.md) — Guide to creating and managing TLS certificates for Kubernetes clusters using OpenSSL, covering CA, client and server certificates, SANs, kube-apiserver, kubelet, and etcd configuration
- [View Certificate Details](sections/07-security/08-view-certificate-details.md) — Guide to locating, inspecting, and auditing Kubernetes TLS certificates, checking SANs, issuers, expirations, and troubleshooting TLS handshake failures.
- [Lab Solution View Certification Details](sections/07-security/09-lab-solution-view-certification-details.md) — Guide to locating Kubernetes control plane certificate files, inspecting certificates with openssl, and troubleshooting kube-apiserver and etcd mutual TLS and connectivity errors.
- [Certificates API](sections/07-security/10-certificates-api.md) — How Kubernetes Certificates API handles certificate signing and rotation by submitting CSRs, administrative review and approval, and secure CA signing and storage
- [Lab Solution Certificates API](sections/07-security/11-lab-solution-certificates-api.md) — Guide to creating, inspecting, approving, denying, and deleting Kubernetes CertificateSigningRequest objects, encoding CSRs, retrieving issued certificates, and handling suspicious certificate requests
- [KubeConfig](sections/07-security/12-kubeconfig.md) — Explains kubeconfig files including structure, clusters, users, contexts, credentials, certificate options, current context, and kubectl commands to view switch and manage contexts.
- [Lab Solution KubeConfig](sections/07-security/13-lab-solution-kubeconfig.md) — Guide to inspecting and managing kubeconfig files, switching contexts, using alternate files, making one default, and troubleshooting client certificate path mismatches that break kubectl authentication.
- [API Groups](sections/07-security/14-api-groups.md) — Explains Kubernetes API groups, resource paths, discovery, core versus named groups, common resources and verbs, and using kubectl proxy for authenticated API access.
- [Authorization](sections/07-security/15-authorization.md) — Describes Kubernetes authorization methods and how to configure API server modes including RBAC, ABAC, Node authorizer, webhook, and AlwaysAllow or AlwaysDeny for access control.
- [Role Based Access Controls](sections/07-security/16-role-based-access-controls.md) — Describes Kubernetes RBAC, creating and binding Roles and RoleBindings, testing permissions with kubectl auth can-i, and limiting namespace scoped access to specific resources
- [Lab Role Based Access Controls](sections/07-security/17-lab-role-based-access-controls.md) — Hands-on lab demonstrating Kubernetes RBAC by inspecting authorization, examining Roles and RoleBindings, and creating namespace Roles and RoleBindings to grant pod and Deployment permissions
- [Cluster Roles](sections/07-security/18-cluster-roles.md) — Explains Kubernetes ClusterRoles and ClusterRoleBindings for granting cluster-wide permissions, contrasts them with namespaced Roles and RoleBindings, and covers examples and best practices
- [Lab Solution Cluster Roles](sections/07-security/19-lab-solution-cluster-roles.md) — Guide to inspecting and creating Kubernetes cluster-scoped RBAC ClusterRoles and ClusterRoleBindings to grant a user node and storage access and verify permissions
- [Service Accounts](sections/07-security/20-service-accounts.md) — Explains Kubernetes ServiceAccounts, their tokens and mounting in Pods, creating and assigning accounts, disabling automatic token mounting, generating external tokens, and applying RBAC least privilege
- [Lab Solution Service Accounts](sections/07-security/21-lab-solution-service-accounts.md) — Guide to diagnosing and fixing Kubernetes ServiceAccount RBAC issues by creating a dedicated ServiceAccount, granting pod-read permissions, testing with a token, and updating the Deployment to auto-mount credentials.
- [Image Security](sections/07-security/22-image-security.md) — Explains container image naming, private registries, Docker and Kubernetes authentication for pulling private images, imagePullSecrets, and best practices for secure, reproducible image deployment
- [Lab Solution Image Security](sections/07-security/23-lab-solution-image-security.md) — Guide to configure Kubernetes to pull container images from a private Docker registry by creating a docker-registry Secret and adding imagePullSecrets to a Deployment to enable authenticated image pulls.
- [Prerequisite Security in Docker](sections/07-security/24-prerequisite-security-in-docker.md) — Primer on Docker security explaining namespaces, user IDs, capabilities, seccomp, and LSMs, and recommending nonroot containers and minimal privileges
- [Security Contexts](sections/07-security/25-security-contexts.md) — Explains Kubernetes securityContext settings for Pods and containers, covering runAsUser runAsGroup fsGroup capabilities best practices and troubleshooting to enforce least privilege.
- [Lab Solution Security Contexts](sections/07-security/26-lab-solution-security-contexts.md) — Walkthrough for Kubernetes securityContext that shows how to inspect container UID, override Pod user per container, and add Linux capabilities like SYS_TIME and NET_ADMIN
- [Network Policies](sections/07-security/27-network-policies.md) — Explains Kubernetes NetworkPolicy basics, ingress and egress rules, sample YAML and CNI enforcement to restrict pod to pod traffic.
- [Developing Network Policies](sections/07-security/28-developing-network-policies.md) — Explains Kubernetes NetworkPolicies to restrict DB Pod ingress so only API Pod can connect on TCP 3306 while allowing other pods unaffected.
- [Lab Solution Network Policies optional](sections/07-security/29-lab-solution-network-policies-optional.md) — Hands-on lab for Kubernetes NetworkPolicies that inspects cluster, analyzes payroll policy, then creates an internal-policy restricting internal pod egress to payroll and mysql
- [2025 Updates Custom Resource Definition CRD](sections/07-security/30-2025-updates-custom-resource-definition-crd.md) — Explains Kubernetes CustomResourceDefinitions, how they register custom API types, persist objects in etcd, validate schemas, and rely on controllers to reconcile state and trigger external actions.
- [2025 Updates Custom Controllers](sections/07-security/31-2025-updates-custom-controllers.md) — Guide to building Kubernetes custom controllers (operators) in Go that manage FlightTicket custom resources, using client-go primitives, sample-controller, and deployment best practices.
- [2025 Updates Operator Framework](sections/07-security/32-2025-updates-operator-framework.md) — Overview of the Kubernetes Operator Framework, explaining CRDs, controllers, packaging, deployment, examples, and using OperatorHub and OLM for operator lifecycle management

<a id="section-08-storage"></a>

### 08. Storage

- [Storage Section Introduction](sections/08-storage/01-storage-section-introduction.md) — Overview of Kubernetes storage primitives and practices for providing durable persistent storage to containers using PersistentVolumes PersistentVolumeClaims StorageClasses CSI drivers and various backends
- [Docker Storage Introduction](sections/08-storage/02-docker-storage-introduction.md) — Explains Docker storage drivers and volume plugins and how they relate to Kubernetes PV PVC and CSI for managing persistent container storage.
- [Storage in Docker](sections/08-storage/03-storage-in-docker.md) — Explains how Docker stores images, containers, and persistent data on Linux, its layered copy on write filesystem, and when to use volumes or bind mounts
- [Volume Driver Plugins in Docker](sections/08-storage/04-volume-driver-plugins-in-docker.md) — Explains Docker volume drivers versus storage drivers, how to use driver-backed volumes, relevant commands, plugins and best practices for provisioning persistent container storage.
- [Container Storage Interface](sections/08-storage/05-container-storage-interface.md) — Explains the Container Storage Interface standard that enables vendor-neutral, pluggable storage drivers for container orchestrators, defining gRPC RPCs for provisioning, attaching, mounting, and lifecycle management.
- [Volumes](sections/08-storage/06-volumes.md) — Explains Kubernetes volumes and storage options, how to persist pod data using volumes, PVs and PVCs with CSI drivers, and best practices for production deployments.
- [Persistent Volumes](sections/08-storage/07-persistent-volumes.md) — Explains Kubernetes PersistentVolumes, PersistentVolumeClaims and StorageClasses for provisioning and managing cluster-scoped persistent storage, access modes, binding, and production best practices.
- [Persistent Volume Claims](sections/08-storage/08-persistent-volume-claims.md) — Explains Kubernetes PersistentVolumeClaims, binding to PersistentVolumes, creation, deletion, reclaim policies, and recommending StorageClass and CSI dynamic provisioning
- [Lab Solution Persistent Volumes and Persistent Volume Claims optional](sections/08-storage/09-lab-solution-persistent-volumes-and-persistent-volume-claims-optional.md) — Guide to persisting Pod logs using hostPath then migrating to PersistentVolume and PersistentVolumeClaim, resolving accessMode mismatches and PVC deletion and reclaim policy behavior
- [Storage Class](sections/08-storage/10-storage-class.md) — Explains Kubernetes StorageClasses and dynamic provisioning of persistent storage compared to static provisioning, including examples, provisioner options, and CSI recommendation
- [Lab Solution Storage Class](sections/08-storage/11-lab-solution-storage-class.md) — Explains Kubernetes StorageClass, PersistentVolume, and PersistentVolumeClaim behavior, emphasizing WaitForFirstConsumer delayed binding, dynamic versus no-provisioner static provisioning, and triggering binding via a Pod

<a id="section-09-networking"></a>

### 09. Networking

- [Networking Introduction](sections/09-networking/01-networking-introduction.md) — Overview of essential Kubernetes networking fundamentals including IP addressing, routing, DNS, network namespaces, CNI, pod networking, service networking, load balancing, and ingress with hands on examples
- [Prerequisite Switching Routing Gateways CNI in kubernetes](sections/09-networking/02-prerequisite-switching-routing-gateways-cni-in-kubernetes.md) — Networking fundamentals for Linux and Kubernetes covering switching routing gateways CNIs CoreDNS and network namespaces with practical commands and troubleshooting
- [Prerequisite DNS](sections/09-networking/03-prerequisite-dns.md) — Introductory Linux DNS guide covering local hosts file, resolver configuration, lookup order, DNS hierarchy and record types, and testing with ping nslookup and dig
- [Prerequisite Network Namespaces](sections/09-networking/04-prerequisite-network-namespaces.md) — Explains Linux network namespaces, connecting them with veth pairs and bridges, and enabling host and external access using routing, IP forwarding, NAT and port forwarding
- [Prerequisite Docker Networking](sections/09-networking/05-prerequisite-docker-networking.md) — Explains Docker single-host networking modes, network namespaces, veth pairs, the docker0 bridge, container communication, and port publishing with iptables NAT to expose services.
- [Prerequisite CNI](sections/09-networking/06-prerequisite-cni.md) — Explains the Container Network Interface standard that defines how container runtimes and plugins configure networking, plugin types, IPAM, and interoperability with examples and Docker exception
- [Cluster Networking](sections/09-networking/07-cluster-networking.md) — Kubernetes cluster networking checklist covering interfaces, IPs, unique hostnames and MACs, required control plane and node ports, firewall checks and troubleshooting commands
- [Lab Solution Explore Environment optional](sections/09-networking/08-lab-solution-explore-environment-optional.md) — A hands-on lab guiding users to inspect Kubernetes cluster nodes and host network interfaces using commands to find IPs, MACs, bridge interfaces, routes, and scheduler ports.
- [Pod Networking](sections/09-networking/09-pod-networking.md) — Explains Kubernetes pod networking, CNI plugins, Linux networking primitives, and options for inter-node routing to provide routable per-pod IPs without NAT.
- [CNI in kubernetes](sections/09-networking/10-cni-in-kubernetes.md) — Explains how Kubernetes uses the Container Network Interface to attach pods to networks, where plugins and configs live, and how kubelet invokes CNI plugins.
- [Lab Solution Explore CNI optional](sections/09-networking/11-lab-solution-explore-cni-optional.md) — Guide to inspecting kubelet and CNI setup to find the container runtime endpoint, CNI binary path, missing plugins, and configured plugins flannel and portmap.
- [ipam](sections/09-networking/12-ipam.md) — Explains Kubernetes Pod IP address management, how CNI plugins allocate and store IPs, typical flows, storage patterns, and best practices recommending host-local IPAM
- [Service Networking](sections/09-networking/13-service-networking.md) — Explains Kubernetes service networking including pod IP allocation, Service ClusterIP types, kube-proxy forwarding with iptables or IPVS, and NodePort and LoadBalancer exposure.
- [Lab Solution Service Networking optional](sections/09-networking/14-lab-solution-service-networking-optional.md) — Hands-on lab to inspect Kubernetes cluster networking, finding node network, Pod CIDR, Service ClusterIP range, kube-proxy count and mode, and deployment method
- [DNS in kubernetes](sections/09-networking/15-dns-in-kubernetes.md) — Explains how in-cluster DNS CoreDNS resolves Kubernetes services and pods, naming conventions, service DNS formats, optional pod records, and resolution examples.
- [CoreDNS in Kubernetes](sections/09-networking/16-coredns-in-kubernetes.md) — Explains how CoreDNS provides in-cluster DNS in Kubernetes, how Pods are configured to use it, Corefile settings, dashed IP hostnames, and forwarding to upstream resolvers.
- [Lab Solution Explore DNS optional](sections/09-networking/17-lab-solution-explore-dns-optional.md) — Explains how to inspect CoreDNS in a Kubernetes cluster, identify pods and service, find the DNS ClusterIP, and locate the Corefile ConfigMap inside CoreDNS pods.
- [Ingress](sections/09-networking/18-ingress.md) — Kubernetes Ingress overview explaining Layer 7 HTTP and HTTPS routing, centralized TLS termination, and host and path based traffic routing implemented by an Ingress controller.
- [Lab Solution Ingress Networking 1 optional](sections/09-networking/19-lab-solution-ingress-networking-1-optional.md) — Guide to inspecting and updating NGINX Ingress resources, changing routes, adding cross‑namespace applications, and using rewrite annotations to strip paths before proxying to backend services.
- [Lab Solution Ingress Networking 2 optional](sections/09-networking/20-lab-solution-ingress-networking-2-optional.md) — Deploying and configuring an NGINX Ingress Controller in Kubernetes to route traffic to video and wear services, expose via NodePort, and troubleshoot HTTP to HTTPS redirect loops.
- [Introduction to Gateway API 2025 Updates](sections/09-networking/21-introduction-to-gateway-api-2025-updates.md) — Explains Gateway API updates, replacing Kubernetes Ingress with controller-agnostic Gateway/GatewayClass/Route model for clearer ownership, structured TLS, multi protocol support, traffic splitting, and filters.

<a id="section-10-design-and-install-a-kubernetes-cluster"></a>

### 10. Design and Install a Kubernetes Cluster

- [Designing a Kubernetes Cluster](sections/10-design-and-install-a-kubernetes-cluster/01-designing-a-kubernetes-cluster.md) — Guidance for designing Kubernetes clusters by aligning architecture, sizing, storage, networking, availability, and provisioning choices to workload and operational requirements.
- [Choosing Kubernetes Infrastructure](sections/10-design-and-install-a-kubernetes-cluster/02-choosing-kubernetes-infrastructure.md) — Practical guidance for choosing and deploying Kubernetes infrastructure, comparing local development setups, self managed turnkey platforms, and hosted cloud services with trade offs and use cases
- [Configuring High Availability](sections/10-design-and-install-a-kubernetes-cluster/03-configuring-high-availability.md) — Guide to designing and configuring a highly available Kubernetes control plane, covering API servers, controller and scheduler leader election, etcd topologies, load balancing, and best practices.
- [etcd in HA](sections/10-design-and-install-a-kubernetes-cluster/04-etcd-in-ha.md) — Guide to deploying and operating etcd in high availability for Kubernetes, covering Raft consensus, quorum, topology, secure installation, and operational best practices.

<a id="section-11-install-kubernetes-the-kubeadm-way"></a>

### 11. Install "Kubernetes the kubeadm way"

- [Deployment With kubeadm Introduction](sections/11-install-kubernetes-the-kubeadm-way/01-deployment-with-kubeadm-introduction.md) — Guide to bootstrapping a production Kubernetes cluster using kubeadm, automating control plane setup, TLS and kubeconfig generation, runtime installation, network add-on, and worker joining.
- [Deployment With Kubeadm Provision VMs With Vagrant](sections/11-install-kubernetes-the-kubeadm-way/02-deployment-with-kubeadm-provision-vms-with-vagrant.md) — Provisioning VirtualBox Vagrant VMs for a three-node kubeadm Kubernetes lab with automated setup.
- [Demo Deployment With Kubeadm](sections/11-install-kubernetes-the-kubeadm-way/03-demo-deployment-with-kubeadm.md) — Guide to bootstrapping a single control plane Kubernetes cluster with kubeadm using containerd and Calico including IPv4 IP forwarding prerequisites and fixes, installation, initialization, worker joins, and validation
- [Lab Solution Install a Kubernetes Cluster using kubeadm](sections/11-install-kubernetes-the-kubeadm-way/04-lab-solution-install-a-kubernetes-cluster-using-kubeadm.md) — Guide to installing a Kubernetes cluster with kubeadm including kernel module and IPv4 forwarding setup, package installation, control plane initialization, joining a worker node, and deploying Calico pod network
- [Install a CNI Network Add-on with Ingress Support After kubeadm Init](sections/11-install-kubernetes-the-kubeadm-way/05-install-cni-and-ingress-after-kubeadm-init.md) — Complete installation notes for Calico CNI and NGINX Ingress Controller after kubeadm init, covering pod CIDR alignment, verification, Ingress resources, cloud LoadBalancer/DNS/cert-manager TLS exposure, NetworkPolicy, and troubleshooting
- [Bootstrap Project Committed and Re-runnable from Scratch](sections/11-install-kubernetes-the-kubeadm-way/06-bootstrap-project-re-runnable-from-scratch.md) — Runbook for the committed, idempotent `scripts/bootstrap-kubeadm.sh` bootstrap: prerequisites, IPv4 forwarding fixes, kubeadm init, Calico/Ingress, clean reset/rebuild, verification, and git workflow

<a id="section-12-troubleshooting"></a>

### 12. Troubleshooting

- [Troubleshooting Section Introduction](sections/12-troubleshooting/01-troubleshooting-section-introduction.md) — Practical Kubernetes troubleshooting guide with hands-on labs covering application, control plane, node, and networking issues using kubectl, logs, diagnostics, and step-by-step remediation workflows
- [Application Failure](sections/12-troubleshooting/02-application-failure.md) — A concise troubleshooting workflow to diagnose Kubernetes application failures by checking user endpoints, Services, pods, logs, and datastore, with commands and common pitfalls.
- [Lab Solution Application Failure](sections/12-troubleshooting/03-lab-solution-application-failure.md) — Step-by-step troubleshooting of a two-tier web and MySQL application on Kubernetes across namespaces, diagnosing DNS, port, selector, credential, and NodePort failures and applying minimal fixes.
- [Control Plane Failure](sections/12-troubleshooting/04-control-plane-failure.md) — Guide to troubleshooting Kubernetes control plane failures by checking node health, control plane components, logs, etcd, certificates, networking, and services to identify root causes.
- [Lab Solution Control Plane Failure](sections/12-troubleshooting/05-lab-solution-control-plane-failure.md) — Troubleshooting Kubernetes control plane failures by fixing static pod manifests for kube-scheduler and kube-controller-manager so scheduling and deployment scaling resume normally
- [Worker Node Failure](sections/12-troubleshooting/06-worker-node-failure.md) — Practical steps to troubleshoot Kubernetes worker node failures, inspect node status, kubelet logs and certificates, diagnose resource or connectivity issues, and follow a checklist to restore node health.
- [Lab Solutions Worker Node Failure](sections/12-troubleshooting/07-lab-solutions-worker-node-failure.md) — Guide to diagnose and fix a Kubernetes worker node marked NotReady by troubleshooting kubelet service, logs, and configuration, then restoring node registration with the control plane
- [Network Troubleshooting](sections/12-troubleshooting/08-network-troubleshooting.md) — Guide to diagnosing Kubernetes service connectivity issues by checking Pods, Services, DNS, CNI and kube-proxy with practical ordered troubleshooting steps.

<a id="section-13-helm-basics-2025-updates"></a>

### 13. Helm Basics (2025 Updates)

- [Helm Introduction](sections/13-helm-basics-2025-updates/01-helm-introduction.md) — Introduction to Helm, explaining how it packages Kubernetes manifests into charts with configurable values for installing, upgrading, rolling back, and managing applications.
- [Installation and Configuration](sections/13-helm-basics-2025-updates/02-installation-and-configuration.md) — Guide to installing and configuring Helm on Linux, macOS, and Windows, including prerequisites, installation methods, verification commands, and troubleshooting for Kubernetes cluster access
- [A quick note about Helm2 vs Helm3](sections/13-helm-basics-2025-updates/03-a-quick-note-about-helm2-vs-helm3.md) — Explains differences between Helm 2 and Helm 3, focusing on removal of Tiller and Helm 3's three-way merge for safer upgrades and rollbacks
- [Helm Components](sections/13-helm-basics-2025-updates/04-helm-components.md) — Overview of Helm components, charts, templating, releases, revisions, repositories, storage, and practical examples for deploying and managing Kubernetes applications.
- [Helm charts](sections/13-helm-basics-2025-updates/05-helm-charts.md) — Overview of Helm charts explaining their structure, templating, values and Chart.yaml metadata, dependency management, installation and best practices for deploying applications on Kubernetes
- [Working with Helm basics](sections/13-helm-basics-2025-updates/06-working-with-helm-basics.md) — Guide to Helm basics for managing Kubernetes applications via CLI, including searching charts, adding repositories, installing and uninstalling releases, and using Artifact Hub.
- [Customizing chart parameters](sections/13-helm-basics-2025-updates/07-customizing-chart-parameters.md) — Guide to customizing Helm chart parameters using chart defaults, --set, custom values files, and local edits, covering precedence, examples, and secret handling best practices.
- [Lifecycle management with Helm](sections/13-helm-basics-2025-updates/08-lifecycle-management-with-helm.md) — Helm release lifecycle management covering installs, revisions, upgrades, rollbacks, and safe handling of persistent data with backups, hooks, and chart specific upgrade requirements

<a id="section-14-kustomize-basics-2025-updates"></a>

### 14. Kustomize Basics (2025 Updates)

- [Kustomize Problem Statement and Ideology](sections/14-kustomize-basics-2025-updates/01-kustomize-problem-statement-and-ideology.md) — Explains using Kustomize to manage Kubernetes manifests by keeping a base and environment overlays to avoid duplicated YAML and simplify environment-specific changes
- [Kustomize vs Helm](sections/14-kustomize-basics-2025-updates/02-kustomize-vs-helm.md) — Comparison of Kustomize and Helm for managing environment-specific Kubernetes manifests, highlighting approaches, trade-offs, and practical tips for teams and CI/CD workflows
- [InstallationSetup](sections/14-kustomize-basics-2025-updates/03-installationsetup.md) — Guide to installing configuring and verifying Kustomize on Linux macOS and Windows including prerequisites installation methods troubleshooting and basic post install checks for Kubernetes manifest management
- [The kustomizationyaml File](sections/14-kustomize-basics-2025-updates/04-the-kustomizationyaml-file.md) — Describes the kustomization.yaml file used by Kustomize to list Kubernetes resources, apply transformations, build manifests, and optionally pipe results into kubectl for deployment.
- [Kustomize Output](sections/14-kustomize-basics-2025-updates/05-kustomize-output.md) — Explains how kustomize build renders final Kubernetes manifests to stdout and how to apply or delete them with kubectl, including piping and kubectl -k usage.
- [Kustomize ApiVersion and Kind](sections/14-kustomize-basics-2025-updates/06-kustomize-apiversion-and-kind.md) — Explains using apiVersion and kind in kustomization.yaml, why to set them, compatibility when upgrading Kustomize, and common commands to build and apply kustomizations
- [Managing Directories](sections/14-kustomize-basics-2025-updates/07-managing-directories.md) — Organizing Kubernetes manifests with Kustomize using root and nested kustomization files to simplify applying resources across directories and CI/CD pipelines
- [Managing Directories Demo](sections/14-kustomize-basics-2025-updates/08-managing-directories-demo.md) — Demonstrates managing Kubernetes manifests across directories using Kustomize, comparing single-root and per-directory approaches and showing build and apply examples
- [Common Transformers](sections/14-kustomize-basics-2025-updates/09-common-transformers.md) — Explains how to use Kustomize common transformers to apply consistent labels, annotations, namespaces, and name prefixes or suffixes across multiple Kubernetes manifests.
- [Image Transformers](sections/14-kustomize-basics-2025-updates/10-image-transformers.md) — Using Kustomize images transformer to update Kubernetes container image names and tags across manifests with examples, commands, and best practices.
- [Transformers Demo](sections/14-kustomize-basics-2025-updates/11-transformers-demo.md) — Guide demonstrating Kustomize transformers and scope using Kubernetes overlays, showing commonLabels, namePrefix and nameSuffix, namespace, commonAnnotations, and image rewriting with examples
- [Patches Intro](sections/14-kustomize-basics-2025-updates/12-patches-intro.md) — Explains Kustomize patches for Kubernetes, detailing JSON Patch and strategic merge methods, targets, operations, examples, and best practices for modifying specific resources.
- [Different Types of Patches](sections/14-kustomize-basics-2025-updates/13-different-types-of-patches.md) — Explains Kustomize JSON 6902 and Strategic Merge patches, inline versus external usage, when to choose each, and best practices for readability and maintainability.
- [Patches Dictionary](sections/14-kustomize-basics-2025-updates/14-patches-dictionary.md) — Shows how to add replace and remove Pod template labels in Kubernetes Deployments using JSON 6902 and Strategic Merge Patch with Kustomize and recommends related best practices
- [Patches List](sections/14-kustomize-basics-2025-updates/15-patches-list.md) — Explains Kustomize list patching for Kubernetes deployments, comparing JSON 6902 index operations and strategic merge by key to add, modify, or remove containers with examples
- [Overlays](sections/14-kustomize-basics-2025-updates/16-overlays.md) — How to use Kustomize overlays and bases to apply environment specific Kubernetes configuration with patches, shared manifests, and portable directory layouts
- [Components](sections/14-kustomize-basics-2025-updates/17-components.md) — Describes Kustomize components for packaging reusable Kubernetes resources, generators, and patches to enable optional features in specific overlays.

<a id="section-15-other-topics"></a>

### 15. Other Topics

- [JSON Path in Kubernetes](sections/15-other-topics/01-json-path-in-kubernetes.md) — Guide to using JSONPath with kubectl to extract, format, sort and present Kubernetes resource JSON, including examples, loops, custom columns, sorting, and best practices.

<a id="section-16-mock-exams"></a>

### 16. Mock Exams

- [Mock Exam 1 Step by Step Solutions](sections/16-mock-exams/01-mock-exam-1-step-by-step-solutions.md) — Step by step solutions for a Kubernetes mock exam covering pod, service, deployment, volume, autoscalers, gateway, node preparation, and Helm upgrade tasks with manifests and verification commands
- [Mock Exam 2 Step by Step Solutions](sections/16-mock-exams/02-mock-exam-2-step-by-step-solutions.md) — Step-by-step solutions and ready-to-apply manifests for Mock Exam 2 Kubernetes tasks, covering StorageClass, Deployments, Ingress, RBAC, HPA, NetworkPolicy, troubleshooting, Calico, and Helm.
- [Mock Exam 3 Step by Step Solutions](sections/16-mock-exams/03-mock-exam-3-step-by-step-solutions.md) — Step-by-step Kubernetes exam solutions covering sysctl, RBAC, StorageClass, ConfigMap, PriorityClass, NetworkPolicy, taints, PVC fixes, kubeconfig, controllers, HPA, HTTPRoute, Helm, and Pod CIDR tasks.
- [Whats Next](sections/16-mock-exams/04-whats-next.md) — Overview and instructions for KodeKloud’s Ultimate CKA Mock Exam Series, showing lab setup, multi cluster workflow, example tasks, commands, and exam time management tips.

## Source

- Course notes: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA
- Page index: https://notes.kodekloud.com/_llms/courses/certified-kubernetes-administrator-cka.txt

Content is adapted from KodeKloud course notes for personal study.
