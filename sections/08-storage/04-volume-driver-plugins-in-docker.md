# Volume Driver Plugins in Docker

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Volume-Driver-Plugins-in-Docker/page.md

> Explains Docker volume drivers versus storage drivers, how to use driver-backed volumes, relevant commands, plugins and best practices for provisioning persistent container storage.

Storage drivers and volume drivers are distinct concepts in Docker:

* Storage drivers manage image and container filesystem layers (for example `overlay2`, `aufs`).
* Volume drivers (or volume plugins) provide persistent storage for containers and let Docker provision volumes on the host or external storage providers.

This guide explains how volume drivers work, how to use driver-backed volumes, and useful commands for working with volume plugins.

## Key differences: Storage drivers vs Volume drivers

| Aspect | Storage driver | Volume driver / Volume plugin |
| - | - | - |
| Purpose | Manage image and container filesystem layering (copy-on-write) | Provide persistent data volumes for containers |
| Typical examples | `overlay2`, `aufs` | `local`, `rexray/ebs`, cloud/block-storage plugins |
| Data location | Layered image/container filesystems | Host path (e.g., `/var/lib/docker/volumes`) or external provider (EBS, GCE PD, NetApp, etc.) |
| Managed by | Docker engine | Docker volume plugins (installed/enabled on the host) |

## Default volume driver

The default volume driver is `local`. Volumes created with the `local` driver store their data on the Docker host, typically under:

* `/var/lib/docker/volumes`

Third-party volume plugins let you provision volumes on external providers such as Azure File Storage, DigitalOcean Block Storage, Google Persistent Disks, NetApp, GlusterFS, Portworx, VMware vSphere, and many others. Some plugins support multiple backends; for example, the RexRay plugin can provision storage on AWS EBS, S3, EMC Isilon / ScaleIO, Google PD, or OpenStack Cinder.

## Using driver-backed volumes

You can use a driver-backed volume by either creating the volume first and then attaching it to a container, or by creating and attaching the volume inline when running the container.

1. Create a volume explicitly, then run the container:

```bash theme={null}
# Create a volume named ebs-vol using the RexRay EBS driver
docker volume create --driver rexray/ebs --name ebs-vol

# Run MySQL and mount the volume at /var/lib/mysql
docker run -it \
  --name mysql \
  --mount type=volume,source=ebs-vol,target=/var/lib/mysql \
  mysql:latest
```

2. Create and attach the volume inline with `--mount` (specifying the volume driver):

```bash theme={null}
docker run -it \
  --name mysql \
  --mount 'type=volume,source=ebs-vol,target=/var/lib/mysql,volume-driver=rexray/ebs' \
  mysql:latest
```

When the container exits, the data in the `ebs-vol` volume remains intact in the external storage (for example, on AWS EBS) and can be reused by other containers.

Volume plugins must be installed and configured on the Docker host (and often require cloud credentials or proper IAM permissions). Install and enable the plugin before attempting to create or mount driver-backed volumes.

## Useful commands

Run these commands to inspect plugins and volumes on your host:

```bash theme={null}
# List installed Docker plugins (including volume plugins)
docker plugin ls

# List Docker volumes and the plugin/driver they use
docker volume ls

# Inspect a specific volume to see driver and mountpoint details
docker volume inspect ebs-vol
```

Driver names and configuration details vary by plugin. Always consult the plugin's documentation for the exact driver string, required configuration, and any provider-specific setup steps (credentials, region, IAM roles, etc.).

## Best practices and troubleshooting

* Install and validate the plugin on each Docker host that will create or attach volumes from that provider.
* Verify required credentials/permissions (for example, IAM roles for AWS EBS) before provisioning volumes.
* Use explicit volume creation when you need predictable names, lifecycle, or to pre-provision storage.
* Use inline `--mount` creation for convenience when you want Docker to create the volume automatically with the specified driver.
* If you see mount or permission errors, check the plugin logs and the provider’s access controls.

## Summary

* Storage drivers manage container/image layering; volume drivers manage persistent volumes.
* The default `local` driver stores data on the host under `/var/lib/docker/volumes`.
* Third-party volume plugins let you provision persistent storage on cloud and external platforms — install and configure them first.
* Use `docker volume create` or the `--mount` flag to create and attach driver-backed volumes to containers.

## Links and references

* [Docker Volumes](https://docs.docker.com/storage/volumes/)
* [Docker plugins documentation](https://docs.docker.com/engine/extend/plugin_api/)
* [RexRay GitHub](https://github.com/rexray/rexray)
* [AWS Elastic Block Store (EBS)](https://aws.amazon.com/ebs/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/2ee28cd3-bb5c-41b4-a22d-02f9aa0704f9)
