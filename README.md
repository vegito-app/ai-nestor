# AI Nestor

**A local-first, containerized execution runtime for autonomous AI software engineers.**

AI Nestor provides AI agents with real software engineering environments rather than restricting them to conversational interfaces or isolated API sandboxes.

It brings together development tools, container orchestration, local inference, persistent agent environments, graphical workstations and autonomous execution capabilities within a reproducible Linux runtime.

Built for developers. Designed for agents.

---

## Overview

AI Nestor is not an AI model.

It is not another chatbot, an LLM wrapper, or a repository-specific coding assistant.

AI Nestor is the infrastructure that allows AI agents to operate as software engineers inside real development environments.

An AI agent running inside Nestor can use the same tools as a human developer:

- Linux terminal and filesystem
- Git repositories
- Docker and Docker Compose
- Programming languages and build systems
- Infrastructure automation tools
- Local and remote AI models
- Graphical applications, when available
- Development and testing environments

The language model provides reasoning capabilities.

Nestor provides the environment in which those capabilities can be exercised.

---

## Design Philosophy

AI Nestor is built around several principles.

### Agents are workstation users

An autonomous coding agent should not necessarily be restricted to a single repository.

It should be able to clone repositories, understand existing development conventions, interact with multiple projects and operate within an explicitly authorized environment.

### Infrastructure before intelligence

An intelligent agent without a reliable execution environment remains limited.

Reproducible tooling, persistent storage, networking, identity management and execution capabilities are foundational components of an autonomous software engineering system.

### Local-first, not local-only

Nestor supports self-hosted execution and local inference while remaining compatible with remote AI providers.

The execution environment and the inference provider are independent architectural concerns.

### Reproducibility

Agent environments should be versioned, rebuildable and replaceable.

The runtime is constructed using Docker images, BuildKit, Docker Buildx Bake, Docker Compose and Make-based automation.

### Composable capabilities

Not every agent requires a graphical desktop, a dedicated GPU or a local inference server.

Nestor is evolving toward a capability-oriented runtime in which deployment configurations can select the components required by their workload.

### Separation of responsibilities

The execution runtime should remain independent of business applications, organizational structures and individual agent personalities.

Agent teams and organization-specific workflows belong in dedicated orchestration layers.

---

## Runtime Variants

AI Nestor is evolving toward two complementary runtime variants.

| Capability | Nestor Full | Nestor Lite |
|---|---|---|
| Linux development environment | Yes | Yes |
| Git and development tooling | Yes | Yes |
| Rootless Docker-in-Docker | Yes | Yes |
| Hermes Agent integration | Yes | Yes |
| Nestor Go runtime | Yes | Yes |
| Agent dashboard and WebUI | Yes | Yes |
| Persistent agent environment | Yes | Yes |
| Remote inference | Supported architecture | Supported architecture |
| Local inference | Configurable | Configurable |
| NVIDIA GPU acceleration | Optional | Optional |
| Graphical Linux desktop | Yes | No |
| VS Code graphical environment | Yes | No |
| OBS integration | Yes | No |
| Headless agent deployment | Possible | Primary use case |

### Nestor Full

A complete AI-enabled developer workstation.

Designed for interactive development, graphical automation, remote desktop sessions, GPU-assisted workflows and human-agent collaboration.

### Nestor Lite

A lightweight, headless execution environment for autonomous software engineering agents.

Designed for independently deployed agents, automated engineering workflows and multi-agent organizations.

Both variants are intended to share the same Nestor application layer while using different underlying Debian image contexts.

The Lite variant is currently under development.

---

## Architecture

```mermaid
flowchart TD
    HUMAN[Human Developer]
    ORCHESTRATOR[External Agent Orchestrator]

    HUMAN --> NESTOR
    ORCHESTRATOR --> NESTOR

    subgraph NESTOR[AI Nestor Runtime]
        HERMES[Hermes Agent]
        GO[Nestor Go Runtime]
        WEB[WebUI and Dashboard]
        TOOLS[Development Toolchain]
        DIND[Rootless Docker-in-Docker]
        STATE[Persistent Agent State]
        GRAPHICS[Optional Graphical Environment]

        WEB --> HERMES
        HERMES --> TOOLS
        HERMES --> STATE
        GO --> TOOLS
        TOOLS --> DIND
    end

    HERMES --> INFERENCE[Local or Remote Inference]
    GO --> INFERENCE

    DIND --> WORKSPACES[Project Development Environments]
    TOOLS --> GIT[Git Repositories]

    GRAPHICS --> DESKTOP[Desktop and Browser Workflows]
```

AI Nestor separates several architectural concerns:

- Agent reasoning and interaction
- Software engineering tools
- Container execution
- Persistent agent state
- Inference infrastructure
- Optional graphical capabilities
- External orchestration

These components can evolve independently.

---

## Core Components

### Hermes Agent

Nestor integrates Hermes Agent as an autonomous agent runtime.

The integration includes:

- Agent execution
- Tool usage
- Persistent agent configuration
- Hermes Gateway
- Hermes Dashboard
- Hermes WebUI

Hermes provides the agent framework, while Nestor provides its underlying execution environment.

AI Nestor does not aim to replace Hermes or reimplement its reasoning and agent management capabilities.

### Local MCP server

The installed Go binary can serve an agent over stdin/stdout. This mode starts
neither the HTTP service nor the task loop and does not need Ollama, Docker,
a desktop or a listening port. Start the binary directly inside the agent's
environment. The container entrypoint writes startup messages to stdout and
must not wrap a stdio session.

Merge this example into the active Hermes profile's `config.yaml` and restart
the client with MCP support installed. Adapt or remove the optional checkout
flags. Paths are absolute **inside the container**.

```yaml
mcp_servers:
  nestor:
    command: /usr/local/bin/ai-nestor
    args:
      - mcp
      - --repo
      - api=/workspaces/api
      - --repo
      - web=/workspaces/web
```

With only `args: [mcp]`, the server advertises three tools.

- `runtime_status` lists configured aliases and startup markers, not live health checks.
- `project_root` uses the existing registry to return `LOCAL_WORKSPACE` or the process working directory.
- `capabilities_list` reads `/tmp/nestor-capabilities.json`. A missing or malformed startup snapshot returns a tool error.

Registering trusted checkouts adds `git_status` and `git_log` (20 subjects).
Call either with e.g. `{"repo":"api"}`. Each command has a 10-second timeout
and a 64 KiB output limit. Duplicate aliases and relative paths are rejected.
Only register trusted local worktrees and Git configurations. Aliases select
checkouts, not GitHub permissions or a sandbox. The server does not clone
projects, grant credentials, expose shell tools, commit or push.

For a local check, run `go test ./nestor/...`. The tests launch the stdio
server, negotiate MCP and check discovery, calls and repository selection.

### Nestor Go Runtime

The repository includes a native Go application exploring programmatic interactions between AI models and software engineering tools.

Its source tree contains components for:

- Command-line interaction
- HTTP interfaces
- Agent configuration
- Ollama integration
- Task execution
- Event processing
- Tool integration
- Git operations
- Docker operations
- Make-based workflows
- Operating system interactions

This application represents an ongoing exploration of how software engineering capabilities can be exposed to autonomous agents through structured interfaces.

### Rootless Docker-in-Docker

Nestor embeds a rootless Docker daemon.

This allows an agent to operate its own container execution environment, including:

- Building Docker images
- Running development containers
- Starting Docker Compose stacks
- Executing integration tests
- Reproducing CI environments
- Managing project-specific services
- Creating temporary execution environments

The intended architecture avoids requiring direct access to the host Docker socket.

Rootless Docker reduces certain privilege requirements but does not, by itself, guarantee strong security isolation from the host.

### Development Toolchain

Nestor inherits its development environment from reusable Debian-based Docker images.

Depending on the selected image, the runtime can provide:

- Go
- Python
- Git
- Docker
- Docker Compose
- BuildKit
- Make
- Terraform
- Google Cloud CLI
- AI development tooling
- Additional project-specific dependencies

The development toolchain is maintained separately from the Nestor application layer.

### Local and Remote Inference

Nestor integrates Ollama for local model execution.

The repository also contains experimental model configurations for Hermes, DeepSeek and Qwen-based workflows.

The target architecture supports both:

- Dedicated local inference
- Shared inference infrastructure

Multiple agent instances should be able to use a common inference service without sharing their development environments or persistent agent state.

### Graphical Workstation

The Full runtime supports a graphical Linux environment inside Docker.

Depending on the underlying image and deployment configuration, graphical capabilities include:

- Weston
- XWayland
- Xpra
- Openbox
- VS Code
- Web browsers
- OBS
- NVIDIA GPU acceleration

These capabilities enable experimentation with graphical debugging, remote development, browser automation and human-agent collaboration.

Graphical capabilities are optional in the target runtime architecture.

### Capability Detection

Nestor includes runtime capability detection.

The environment can report available tools and hardware capabilities, including:

- Docker
- Terraform
- Google Cloud CLI
- VS Code
- OBS
- NVIDIA GPU availability

Capability information is exposed as JSON.

This allows external components to inspect the execution environment rather than assuming that every Nestor instance provides the same capabilities.

---

## Multi-Agent Architecture

Nestor is designed to serve as an execution unit for larger autonomous engineering systems.

Instead of running every agent inside a single shared workstation, an external orchestrator can instantiate independent Nestor environments.

```mermaid
flowchart TD
    HUMAN[Human Supervisor]
    ORCHESTRATOR[Engineering Orchestration Layer]

    HUMAN --> ORCHESTRATOR

    ORCHESTRATOR --> A[Agent A - Nestor Lite]
    ORCHESTRATOR --> B[Agent B - Nestor Lite]
    ORCHESTRATOR --> C[Agent C - Nestor Lite]

    A --> DA[Dedicated Docker Daemon]
    B --> DB[Dedicated Docker Daemon]
    C --> DC[Dedicated Docker Daemon]

    A --> SA[Persistent Agent State]
    B --> SB[Persistent Agent State]
    C --> SC[Persistent Agent State]

    A --> LLM[Shared Inference Service]
    B --> LLM
    C --> LLM

    A --> GIT[Git Repositories]
    B --> GIT
    C --> GIT
```

Each instance can be provisioned with its own:

- Agent identity
- Persistent configuration
- Workspace
- Docker daemon
- Credentials
- Agent personality
- Authorized resources

The orchestration layer remains responsible for task assignment, communication, authorization, supervision and organizational policies.

Nestor remains responsible for the execution environment.

---

## Networking Model

Nestor distinguishes between several networking boundaries.

### Runtime-local services

Services running inside a Nestor instance may communicate through loopback addresses or Unix sockets.

Examples include:

- Local Docker socket
- Hermes Dashboard
- Local inference services
- Internal application endpoints

### Deployment networks

Use `NESTOR_NETWORK_NAME=avalanche make nestor-ai-network-ensure` to prepare
a dedicated external network. Keep the same setting in the shell or project
`.env` when launching the stack. The Make target uses Docker Compose and
`jq` to read the resolved network name. The default is `ai-nestor`.
The legacy variable `NESTOR_NETWORK` still works when the new one is unset
or empty. Raw Compose requires the external network to exist already.

Use distinct Compose project names, host ports and persistent storage for
concurrent stacks. Keep the aliases `ai-nestor`, `ollama` and `hermes` on
their respective project networks. This setting does not change host port
bindings or the inner Docker daemon's networks.

Run `bash tests/network.sh` to check the network selection without a daemon.

Docker Compose networks provide communication between explicitly connected services.

Typical integrations include:

- Shared inference servers
- Agent orchestration services
- Development infrastructure
- Reverse proxies
- Monitoring services

### External access

Services may be exposed through deployment-specific infrastructure, including:

- Reverse proxies
- VPNs
- Private DNS
- Authenticated gateways
- Remote development access

External service exposure is a deployment concern.

The runtime should not require organization-specific DNS names or fixed container identities.

---

## Repository Structure

```text
ai-nestor/
├── Dockerfile
├── docker-bake.hcl
├── docker-compose.yml
├── docker-compose-dev.yml
├── docker-compose-up.sh
│
├── container-entrypoint.sh
├── container-install.sh
├── container-agent-start.sh
├── container-healthcheck.sh
├── container-capabilities-detect.sh
│
├── Makefile
├── compose.mk
├── docker.mk
├── go.mk
├── nestor.mk
├── ollama.mk
│
├── Modelfile.hermes-deepseek
├── Modelfile.hermes-deepseek-32k
├── Modelfile.hermes-qwen
│
├── go.mod
├── go.sum
│
├── nestor/
│   ├── main.go
│   ├── docker.go
│   ├── git.go
│   ├── make.go
│   ├── ollama.go
│   ├── os.go
│   ├── tool.go
│   ├── internal/
│   │   ├── agent/
│   │   ├── cli/
│   │   ├── http/
│   │   ├── task/
│   │   └── tool/
│   └── tests/
│
├── AGENT.md
└── README.md
```

The repository contains both the container runtime integration and the native Go application.

Infrastructure-specific deployments and business application code are maintained separately.

---

## Building

### Prerequisites

- Docker Engine
- Docker Compose v2
- Docker Buildx
- GNU Make
- Access to the required base images
- NVIDIA Container Toolkit for GPU-enabled deployments

The project uses Docker Buildx Bake to define image contexts, build targets, tags, platforms and cache strategies.

### Inspect build configuration

```bash
docker buildx bake --print
```

### Build the standard runtime

```bash
docker buildx bake vegito-nestor --load
```

### Build and publish multi-platform images

```bash
docker buildx bake vegito-nestor-ci --push
```

The build configuration targets:

- `linux/amd64`
- `linux/arm64`

Actual platform compatibility depends on the underlying images and selected runtime capabilities.

### Development

The repository provides Make-based automation and a dedicated development Compose configuration.

```bash
docker compose -f docker-compose-dev.yml config
```

### Deployment

Inspect the deployment configuration before starting the runtime:

```bash
make nestor-container-config-check
```

```bash
make nestor-container-up
```

```bash
docker compose ps
```

```bash
docker compose logs -f
```

The current deployment configuration originates from a self-hosted development infrastructure and may require environment-specific adjustments.

A standalone, portable deployment experience is an active development objective.

---

## Security Model

Autonomous software engineering agents operate powerful tools and may have access to sensitive infrastructure.

Nestor treats security as an architectural concern rather than relying exclusively on agent instructions.

The intended deployment model includes:

- Independent agent identities
- Explicit credential provisioning
- Least-privilege authorization
- Separate persistent environments
- Dedicated Docker execution environments
- Restricted network access
- Controlled access to source repositories
- Human supervision for sensitive operations
- External secret management

Deployment-specific secrets must not be embedded in public images or committed to source control.

Docker API endpoints, agent dashboards and inference services should not be exposed publicly without appropriate authentication and network controls.

Some Docker-in-Docker configurations require privileged outer containers. Such configurations must not be treated as hardened security boundaries for untrusted workloads.

Nestor is currently experimental and has not undergone a formal security audit.

---

## Project Status

**Experimental — actively developed and used in a self-hosted engineering environment.**

Current implementation includes:

- Containerized development runtime
- Native Go application
- Rootless Docker-in-Docker integration
- Ollama integration
- Hermes integration
- Hermes Gateway, Dashboard and WebUI
- Runtime capability detection
- Graphical development environment
- Docker Compose deployment
- Buildx Bake image definitions
- Make-based automation
- Robot Framework test definitions

Current development priorities include:

- Stabilizing runtime initialization and supervision
- Introducing the headless Nestor Lite variant
- Improving deployment portability
- Removing environment-specific networking assumptions
- Supporting independent agent instances
- Sharing inference infrastructure across agents
- Improving credential lifecycle management
- Strengthening runtime isolation
- Improving health checks and integration testing

The project is evolving from an AI-enabled workstation toward a reusable autonomous engineering runtime.

---

## Roadmap

### Runtime

- Full and Lite image variants
- Capability-driven service initialization
- Configurable service exposure
- Improved process supervision
- Bounded startup and readiness checks
- Portable deployment configuration

### Agent infrastructure

- Independent agent environments
- Persistent agent configuration
- External identity and secret management
- Shared inference services
- Integration with external agent orchestration systems

### Developer experience

- Improved installation documentation
- Reproducible development environments
- Automated integration tests
- Runtime observability
- Remote development workflows

### Human-agent collaboration

- Voice-driven interaction
- Jitsi integration
- Graphical collaboration
- OBS-assisted demonstrations
- Autonomous engineering workflows
- Multi-agent software development

---

## Related Projects

AI Nestor is part of a broader exploration of self-hosted software engineering infrastructure.

Related projects include:

- **DockerSphere** — reusable containerized development environment foundations.
- **Avalanche** — an experimental organization of autonomous AI software engineers built around independently deployed agent runtimes.
- **Vegito** — an application ecosystem used to develop and exercise real-world software engineering workflows.

These projects represent distinct architectural layers.

AI Nestor focuses on the execution runtime, not application business logic or organization-specific agent management.

---

## Technology Stack

| Domain | Technologies |
|---|---|
| Runtime application | Go |
| Operating system | Debian Linux |
| Containerization | Docker, rootless DinD |
| Image construction | BuildKit, Docker Buildx Bake |
| Service orchestration | Docker Compose |
| Automation | GNU Make, Bash |
| Agent framework | Hermes Agent |
| Inference | Ollama |
| Graphics | Weston, XWayland, Xpra, Openbox |
| GPU | NVIDIA |
| Development environment | VS Code |
| Streaming | OBS |
| Testing | Robot Framework |
| Infrastructure integration | Terraform, Google Cloud |

---

## Vision

The objective of AI Nestor is not to build another interface for talking to a language model.

It is to explore the infrastructure required to make AI agents effective participants in software engineering.

An autonomous agent should be able to operate within a real development environment, understand existing engineering conventions, execute tools, validate its work and collaborate with other agents and human developers.

The future of AI-assisted software engineering is not exclusively a question of model intelligence.

It is also a question of execution environments, infrastructure, identity, security, reproducibility and orchestration.

AI Nestor explores that infrastructure layer.

---

## Acknowledgements

AI Nestor builds upon existing open-source technologies and communities, including Docker, Debian, Go, Ollama, Hermes Agent, Xpra, Weston and the broader Linux ecosystem.

The project focuses on integrating these technologies into a coherent software engineering runtime.

---

## License

A license has not yet been selected.

Public source availability does not imply permission to redistribute, modify or commercially exploit this project beyond applicable legal rights.

---

## Author

**David Berichon**

Software Engineer — Backend Systems, Cloud Infrastructure, Developer Platforms and Autonomous AI Engineering.

GitHub: [davidberichon](https://github.com/davidberichon)
## Startup and readiness

The Compose launcher provisions any requested CDI device before recreating
Nestor in detached mode, returns the original
Compose error on startup failure, and then waits up to
`NESTOR_STARTUP_TIMEOUT` seconds (default: 900). It also fails if the
container stops running. Startup logs are followed during this wait.

The gateway's Webapp must serve valid Hermes JSON on `/api/status` both
directly and through port 9229. If the endpoint requires authentication,
at least one provider must be registered. A TCP listener alone is not
readiness. The startup marker is removed when these probes fail and restored
when they recover; the Docker healthcheck independently probes both endpoints.
The optional SSH bridge's startup result is recorded in the marker as
`ssh_bridge` (`disabled`, `ready`, or `failed`).

Configure Hermes Webapp authentication before starting an instance with an
external `webapp.public_url`. For example, as the Nestor user, run
`hermes webapp password` or configure your intended OAuth/token provider.
The launcher never removes the URL or disables the authentication gate.

For a **private lab/VPN only** using the bundled password provider, provision
the password once in the persistent Hermes default profile:

```sh
hermes -p default webapp password
```

Set `NESTOR_HERMES_WEBAPP_AUTH_PROVIDER=basic` in the Compose environment
(on the host or in the deployment .env). Before the gateway starts, Nestor
then idempotently enables the bundled basic auth plugin with
`hermes -p default plugins enable basic`. It never generates, prompts for,
rotates or copies the password into Docker environment variables.
The existing readiness probe still requires a provider when the external
Webapp URL requires authentication. The default `configured` leaves
operator-managed OAuth/OIDC, token and plugin configuration unchanged.
Do not expose password-only Hermes Webapp directly to the public internet.

Offline provider selection tests:

```sh
python3 hermes/tests/webapp-auth.py
```

Run the offline startup regression tests with:

```sh
python3 ssh-bridge/tests/startup.py
```

## GPU modes and native CDI for rootless DinD

The root Compose file is hardware-neutral. The launcher and Make select
one hardware override:

- `NESTOR_GPU_MODE=nvidia`: original NVIDIA runtime and
  `/dev/nvidia0`, via `docker-compose-nvidia.yml`.
- `NESTOR_GPU_MODE=cdi-dind`: native Docker CDI and `runc`, via
  `docker-compose-cdi.yml`.
- `NESTOR_GPU_MODE=none` (default): runc, no explicit GPU injection; this is not GPU
  isolation because the Nestor container remains privileged.

Automatic VSCode startup uses quiet Compose validation rather than printing
interpolated environment variables. Use `nestor-container-config-show` only
for local troubleshooting: the resolved configuration may contain secrets.

Raw Compose commands must include the intended GPU override explicitly;
the base file alone no longer selects NVIDIA.

The NVIDIA device-node modification hook inserts a mount under procfs
that prevents mounting a fresh procfs in Nestor's nested user namespace.
The CDI variant omits only that hook in a distinct device specification,
`vegito.app/gpu-dind=all`. It does not alter the normal NVIDIA CDI
specification, runtime configuration, or other containers. This is a
deliberate opt-in because it removes the hook's device-node protection
for users of this CDI device. It is not a GPU access-control boundary.

Use Docker Engine >= 28.3 and Compose >= 2.24.4. NVIDIA Container
Toolkit must support vendor/class selection and disabling individual
hooks. Prefer 1.20.3 or later (1.20.2 has a documented CDI user
namespace startup issue).

On the **Linux host of the native Docker daemon**, before deploying:

```sh
# Preview never creates a CDI specification or asks for sudo.
make NESTOR_GPU_MODE=cdi-dind NESTOR_SSH_BRIDGE=true nestor-container-config-check

# Authorize the packaged nvidia-ctk binary only when a new spec is needed.
sudo -v
make NESTOR_GPU_MODE=cdi-dind NESTOR_SSH_BRIDGE=true \
     NESTOR_SSH_BRIDGE_HOST_PORT=22023 nestor-container-up
```

The launcher provisions the custom CDI device before Compose up when it
is missing, using non-interactive sudo (or an already-root host user).
If sudo is unavailable, the launcher prints the exact manual command and
fails before recreating the existing container. It never silently falls back
to another GPU mode. Without any GPU or bridge options, startup does not
require CDI or sudo. The spec
is generated at `/var/run/cdi/vegito-gpu-dind.yaml`; existing registered
devices are reused. After a driver change, regenerate this custom file
on the host before recreating Nestor. To manage provisioning separately
or use a remote Docker context, set `NESTOR_CDI_PROVISION=false` and
install the specification on the daemon host first:

```sh
sudo nvidia-ctk cdi generate --vendor=vegito.app --class=gpu-dind \
    --disable-hook=disable-device-node-modification \
    --output=/var/run/cdi/vegito-gpu-dind.yaml
nvidia-ctk cdi list
```

No CDI provisioning takes place inside the nested rootless Docker daemon
or SSH bridge. Validate both GPU access and nested container creation
on the actual host before using this mode routinely.

Offline launcher regression tests (run from a workstation, not a container):

```sh
python3 hardware/tests/gpu.py
```

## Optional SSH bridge inside Nestor

The generic image and Compose service come from
`vegito-app/docker-over-ssh-bridge`. By default Nestor reuses the existing
`/workspaces/docker-ssh-bridge` checkout. It never resets or updates that
checkout. If absent, the installer clones the repository at the commit
specified by `NESTOR_SSH_BRIDGE_REF`. Set `NESTOR_SSH_BRIDGE_WORKTREE` to an
absolute path inside Nestor to use an independent checkout, and
`NESTOR_SSH_BRIDGE_REPO` to an authenticated Git URL if necessary.

Before deploying, provision the agent's **public** key in the instance-local
`.containers/project/ssh/authorized_keys` file in the Nestor workspace
on the lab host. This file is separate from
the generic bridge checkout; the latter's `authorized_keys` is never read,
copied or modified. Installation creates an empty file if absent and
preserves existing entries. An empty or missing file prevents SSH startup.
Keep private keys on the client machine. Do not commit the instance file.

For example, from the AI Nestor workspace as its owner:

```sh
umask 077
mkdir -p .containers/project/ssh
touch .containers/project/ssh/authorized_keys
# Append the intended public key (one line), not the private key.
```

The bridge uses `.containers/project/ssh`. If its authorization file is absent,
installation keeps using a populated legacy `$CONTAINER_DATA/project/ssh/authorized_keys`
(default `.containers/nestor/project/ssh/authorized_keys`). No keys are copied.
An empty canonical file disables access even when legacy keys remain.
Restart the bridge after changing its authorization file. Startup copies
the file into the SSH configuration of the container's root user.

Deploy on pc-vanves, using the existing Make targets:

```sh
# The default bind address is 10.6.6.2. Override it for other hosts.
make NESTOR_SSH_BRIDGE=true nestor-container-config-check
make NESTOR_SSH_BRIDGE=true server-rebuild
```

The startup and installation scripts are baked into the Nestor image; build
or pull the updated image before the first deployment. Use the same options
on subsequent deployments. Set
`NESTOR_SSH_BRIDGE_BIND` to the intended private IP, and optionally
`NESTOR_SSH_BRIDGE_HOST_PORT` (default 22023). An externally reachable
binding should be restricted to the intended network. With host loopback,
use an existing authorized SSH forward to pc-vanves. The service inside
Nestor listens on its container interface to support the outer port mapping.
No Docker TCP port is published by the bridge.

From the AI Nestor workspace inside Nestor, verify:

```sh
bash "${NESTOR_DIR:-$PWD}/ssh-bridge/ssh-container-up.sh" check
bash "${NESTOR_DIR:-$PWD}/ssh-bridge/ssh-container-up.sh" logs
```

The preflight starts a disposable container with no mounts or devices. If
runc cannot mount /proc, investigate the outer container and kernel first.
The optional bridge logs a failure and Nestor continues without SSH.
No attempt is made to modify outer security settings automatically.

Compare the Ed25519 host fingerprint printed on successful startup before
accepting the SSH host key. Authenticate as `root` in the nested namespace:

```sh
ssh -i ~/.ssh/ai-nestor-bridge -p 22023 root@NESTOR_PRIVATE_ADDRESS
docker info --format '{{.ID}}'
```

Compare the daemon ID with Nestor's rootless daemon. Root in the nested
namespace maps to Nestor's unprivileged user. The agent can nevertheless
control the entire inner daemon and access workspaces writable by Nestor.
Treat this as a trusted agent environment. A private workspace and daemon
state outside shared paths are needed for stronger isolation. The separate
host-key volume survives bridge recreation.

The wrapper mounts Nestor's existing scripts and overrides the native
bridge entrypoint, environment, mounts, ports and devices. It never uses
the outer Docker socket or starts the generic unauthenticated Docker TCP
proxy. If the rootless daemon restarts, recreate the bridge to refresh the
socket bind mount.

Offline check (Compose supporting !override and !reset):
```sh
bash ssh-bridge/tests/config.sh /path/to/docker-over-ssh-bridge
```
Decode and verify the rendered config before deploying. Real runc, SSH and
socket access require the Linux host and must be tested separately.

## GitHub Apps

See the [GitHub App setup and rotation guide](github-apps/README.md) for
the opt-in HTTPS helper, scoped gh commands and independent metrics issuer.
