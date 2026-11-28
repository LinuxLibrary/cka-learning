# Deployment With Kubeadm Provision VMs With Vagrant

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Deployment-With-Kubeadm-Provision-VMs-With-Vagrant/page.md

> Provisioning VirtualBox Vagrant VMs for a three-node kubeadm Kubernetes lab with automated setup.

In this lesson we’ll provision VMs for a kube-node2 lab cluster: one Kubernetes control plane (master) and two worker nodes. The environment uses VirtualBox as the hypervisor and Vagrant to automate spinning up VMs with a reproducible configuration. Using Vagrant ensures each user can bring up the same VM layout with a single command.

Why follow this approach?

* Reproducible local Kubernetes labs for practicing kubeadm-based installs.
* Consistent network and host configuration across machines.
* Simple automation for VM creation, provisioning, and SSH access.

Prerequisites

* Install VirtualBox (download from [https://www.virtualbox.org](https://www.virtualbox.org)).
* Install Vagrant (installation documentation at [https://www.vagrantup.com/docs](https://www.vagrantup.com/docs)).

![A screenshot of the VirtualBox "Download VirtualBox" webpage showing version 7.0.6 platform packages, links, and documentation. The page header and VirtualBox logo are visible along with a left-side navigation menu.](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Deployment-With-Kubeadm-Provision-VMs-With-Vagrant/virtualbox-download-page-7-0-6.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=a6cbc837b85b80d816f3b3cf78b74337)

Get the prepared Vagrantfile and provisioning scripts

1. Clone the course repository (replace `<repo-owner>` and `<repo-name>` with the real values for your copy):

```bash theme={null}
git clone https://github.com/<repo-owner>/<repo-name>.git
```

2. Change into the repository and confirm the Vagrantfile is present:

```bash theme={null}
cd certified-kubernetes-administrator-course
ls -la
# you should see Vagrantfile listed
```

Inspect the Vagrantfile
Open the Vagrantfile in a text editor to understand how the VMs are defined. The provided Vagrantfile creates one master and two worker nodes and puts them on a host-only network (192.168.56.0/24). It also mounts the repository into each VM at `/vagrant` and runs shell provisioners to configure `/etc/hosts` and DNS.

Key excerpts (abridged) from the Vagrantfile:

```ruby theme={null}
# Define the number of master and worker nodes
NUM_MASTER_NODE = 1
NUM_WORKER_NODE = 2

IP_NW = "192.168.56."
MASTER_IP_START = 1
NODE_IP_START = 2

Vagrant.configure("2") do |config|
  config.vm.box = "ubuntu/bionic64"
  config.vm.box_check_update = false

  # Provision Master Nodes
  (1..NUM_MASTER_NODE).each do |i|
    config.vm.define "kubemaster" do |node|
      node.vm.provider "virtualbox" do |vb|
        vb.name = "kubemaster"
        vb.memory = 2048
        vb.cpus = 2
      end
      node.vm.hostname = "kubemaster"
      node.vm.network :private_network, ip: IP_NW + "#{MASTER_IP_START + i}"
      node.vm.network "forwarded_port", guest: 22, host: "#{2710 + i}"

      node.vm.provision "setup-hosts", type: "shell", path: "ubuntu/vagrant/setup-hosts.sh" do |s|
        s.args = ["enp0s8"]
      end

      node.vm.provision "setup-dns", type: "shell", path: "ubuntu/update-dns.sh"
    end
  end

  # Worker node provisioning follows a similar pattern
end
```

Notes about the configuration

* Base box: `ubuntu/bionic64`.
* Host-only network: `192.168.56.0/24` (configured via `node.vm.network :private_network`).
* SSH forwarding: the Vagrantfile forwards each VM’s port 22 to a host port, allowing `vagrant ssh` and direct SSH via the forwarded port.
* Provisioners: the scripts `setup-hosts.sh` and `update-dns.sh` are run inside each VM to populate `/etc/hosts` and update DNS.

Bring up the VMs
Vagrant simplifies the lifecycle of these VMs. Typical workflow:

1. Check VM state:

```bash theme={null}
vagrant status
```

Example output when machines are not yet created:

```text theme={null}
Current machine states:

kubemaster     not created (virtualbox)
kubenode01     not created (virtualbox)
kubenode02     not created (virtualbox)

For more information about a specific VM, run `vagrant status NAME`.
```

2. Create and provision all VMs:

```bash theme={null}
vagrant up
```

This will:

* Download the base box (`ubuntu/bionic64`) if needed.
* Create and configure the VirtualBox VMs.
* Run the configured shell provisioners (e.g., `/vagrant/ubuntu/vagrant/setup-hosts.sh`).

A successful `vagrant up` shows logs like:

```text theme={null}
==> kubemaster: Importing base box 'ubuntu/bionic64'...
==> kubemaster: Setting the name of the VM: kubemaster
==> kubemaster: Preparing network interfaces based on configuration...
    kubemaster: Adapter 1: nat
    kubemaster: Adapter 2: hostonly
==> kubemaster: Forwarding ports...
    kubemaster: 22 (guest) => 2711 (host)
==> kubemaster: Waiting for machine to boot. This may take a few minutes...
    kubemaster: SSH address: 127.0.0.1:2711
    kubemaster: SSH username: vagrant
    kubemaster: SSH auth method: private key
==> kubemaster: Machine booted and ready!
==> kubemaster: Running provisioner: setup-hosts (shell)...
==> kubemaster: Running provisioner: setup-dns (shell)...
```

After provisioning completes, verify all VMs are running:

```bash theme={null}
vagrant status
```

Example:

```text theme={null}
Current machine states:

kubemaster     running (virtualbox)
kubenode01     running (virtualbox)
kubenode02     running (virtualbox)
```

Common commands

| Task | Command | Notes |
| - | - | - |
| List VM states | `vagrant status` | Shows created/running state for each VM. |
| Create & provision VMs | `vagrant up` | Creates all VMs configured in the Vagrantfile. |
| SSH into a VM | `vagrant ssh <name>` | Example: `vagrant ssh kubemaster`. Uses forwarded SSH port and private key. |
| Destroy VMs | `vagrant destroy -f` | Removes the VMs created by Vagrant. |

Troubleshooting: Guest Additions

If you see a message about Guest Additions version mismatch (for example, "Guest Additions Version: 5.2.42, VirtualBox Version: 6.1"), it usually does not prevent SSH or provisioning. However, shared folder (synced folder) support can fail in some cases. If you encounter shared-folder problems, install matching Guest Additions inside the VM or update VirtualBox on the host so versions align.

Connect to the VMs
Use Vagrant’s SSH convenience command to open an interactive shell on any node:

```bash theme={null}
# Connect to master
vagrant ssh kubemaster

# Connect to first worker
vagrant ssh kubenode01

# Connect to second worker
vagrant ssh kubenode02
```

A sample session inside a worker node:

```text theme={null}
vagrant@kubenode02:~$ uptime
 09:32:23 up  3:00,  1 user,  load average: 0.01, 0.05, 0.02

vagrant@kubenode02:~$ logout
```

After logout you return to your host shell. Repeat `vagrant ssh <name>` to access other nodes.

![A screenshot of a GitHub repository page for a "Certified Kubernetes Administrator (CKA) Course." It shows the file list (folders like docs, images, resources), the README header with course sections, and repo metadata such as stars, forks, and contributors.](https://mintcdn.com/kodekloud-c4ac6d9a/-XczbL3T0rqckZCZ/images/Certified-Kubernetes-Administrator-CKA/Install-Kubernetes-the-kubeadm-way/Deployment-With-Kubeadm-Provision-VMs-With-Vagrant/cka-course-github-repo-screenshot.jpg?fit=max\&auto=format\&n=-XczbL3T0rqckZCZ\&q=85\&s=304489077934b68435eb219288a67852)

Summary checklist

* Install VirtualBox and Vagrant on the host machine.
* Clone the course repository to obtain the Vagrantfile and provisioning scripts.
* Inspect the Vagrantfile to learn about VM roles, memory/CPU, network, and forwarded ports.
* Run `vagrant up` to create and provision `kubemaster`, `kubenode01`, and `kubenode02`.
* Use `vagrant ssh <name>` to connect to each node and validate the environment.

Next steps
After the VMs are provisioned and reachable, proceed to:

* Initialize the Kubernetes control plane on the master node with `kubeadm init`.
* Configure `kubectl` on the master and copy the join command to add worker nodes.
* Run `kubeadm join` on each worker to complete the cluster setup.

Links and references

* VirtualBox: [https://www.virtualbox.org](https://www.virtualbox.org)
* Vagrant documentation: [https://www.vagrantup.com/docs](https://www.vagrantup.com/docs)
* Kubernetes (kubeadm): [https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/357c2670-c16c-49ac-aa27-8af52523afde/lesson/1b4c8ff7-10f1-4f8b-a18c-cbecba04f3bb)
