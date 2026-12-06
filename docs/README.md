# AWS lab documentation

[Back to repository README](../README.md)

These instructions begin with a clean workstation and a new lab. Choose one workstation operating system; Windows and Linux create the same cloud resources.

| Guide | What you will learn |
|---|---|
| [First complete build](first-build.md) | Ordered checklist from a clean workstation to all seven VMs, including keys and acceptance checks |
| [Prerequisites](prerequisites.md) | Accounts, permissions, downloads, billing and placeholders |
| [Windows setup](windows-setup.md) | Install Git, Terraform and cloud CLI; authenticate; clone; plan and apply using PowerShell |
| [Linux setup](linux-setup.md) | Clean Ubuntu installation path, other distribution guidance, Bash authentication and deployment |
| [Compute lifecycle](compute.md) | Independent build/destroy/stop/start, image checks, credentials and public-IP release |
| [Local LLM coding guide](local-llm.md) | Beginner workflow: prompts, edits, review, mocked tests and local Git checkpoints |
| [Architecture](architecture.md) | Subnets, routing, security boundaries and independent compute integration |
| [Pricing](pricing.md) | Estimated VM/storage costs and resources outside the estimate |
| [Operations](operations.md) | Explain commands, inspect resources, compute connectivity checks, state and teardown |
| [Troubleshooting](troubleshooting.md) | Resolve install, authentication, plan and network problems |
| [Validation](validation.md) | What was tested and what still requires a real cloud deployment |

Recommended order: first-build checklist → prerequisites → your OS setup guide → compute → remote access → operations. Read pricing before `apply`. No prior Git, Terraform or cloud CLI installation is assumed.

[Remote access guide](remote-access.md): Windows jump host, optional Linux WireGuard/Tailscale access, and optional Azure–AWS WireGuard routing.
