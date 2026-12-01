# Container Hardening Assessment

## 1. Overview

Project: Secure DevSecOps Pipeline
Target image: dso-app:1.2
Container name: dso3
Application user: appuser
Container runtime: Docker
Assessment date: 2026-11-29

### Description

The purpose of this document is to detail and describe the container security leveraged
by the project Docker container. As a part of this, documentation of the container security 
commands also includes the rational of why these commands were used. 
This is not an exhaustive list of possible container security options, but is meant to show another
layer of security as a part of our defense in depth demonstrated in this security project.

The following is the command used in the creation of the container:

`sudo docker run -d \`
  `--name dso3 \`
  `--read-only \`
  `--cap-drop=ALL \`
  `--security-opt no-new-privileges:true \`
  `--memory=256m \`
  `--cpus=0.5 \`
  `--pids-limit=100 \`
  `--tmpfs /tmp:rw,noexec,nosuid,size=64m \`
  `--tmpfs /home/appuser/.gunicorn:rw,noexec,nosuid,size=64k \`
  `-p 5000:5000 \`
  `dso-app:1.2`

### Read Only

**--read-only**

This command sets the container to prevent any user from being able to write or execute files.
From a security perspective this prevents any attackers who obtain RCE from creating new files with impunity
or executing scripts of their own design. This makes it harder for potential attackers who might breach the
web application from further escalating their permissions from the basic user generated during image creation.

#### Limitations

As a necessity for deployment, a write accessible file systems were created at /tmp and 
/home/appuser/.gunicorn. Without these writeable file systems, the container could not be built, see:

**--tmpfs /tmp:rw,noexec,nosuid,size=64m**
**--tmpfs /home/appuser/.gunicorn:rw,noexec,nosuid,size=64k**

As a mitigating control, these folders have been given the following controls:
- `noexec`
  - Prevents an attacker from executing files within the writeable folders
- `nosuid`
  - Prevents the use of suid binaries in the respective folders
- `size=foo`
  - Limits the size of the writeable folders to prevent an over allocation of memory to crash the container

### Limitng shell capabilities

**--cap-drop=ALL**

Processes by default can often have components of root to perform actions on the machine such as
killing processes, setting SUID binaries, or changing ownership of files and directories. This command
removed the ability of the shell from being able to directly perform any of these capabilities. 
Since our container has no intentional external user, there is no reason to give a potential attacker the 
shell privileges which might give them the ability to escalate or move laterally.

### Preventing the use of SUID

**--security-opt no-new-privileges:true**

This command prevents a user or processes from using a binary that requires higher privileges to use. 
This control prevents internal users from being able to potentially escalate their privileges 
through use of binaries which are more privileged than the base user. 

### Memory and resource limitations

**--memory=256m**
**--cpus=0.5**
**--pids-limit=100**

This control is designed to limit the container resource usage by limiting RAM, cpu, and process
count available to the container. The reduces the containers capacity to draw from the hosts resources.
If an attacker gained access to the system and found a way to consume large amounts of resources, this control
would limit their capacity to overload the host machine. 

### Network Exposure

**-p 5000:5000**

This maps the host port 5000 to the container port of 5000 which is the port used by the Gunicorn application
Currently Docker does not have an IP specification and is therefore broadcasting on all host interfaces.
This could be controlled by specifying an IP, but this can be added later or changed by a potential user
of this repo to reflect a preferred port. 
