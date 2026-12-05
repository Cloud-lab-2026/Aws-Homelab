# AWS lab documentation

[Back to repository README](../README.md)

These instructions begin with a clean workstation and a new lab. Choose one workstation operating system; Windows and Linux create the same cloud resources.

| Guide | What you will learn |
|---|---|
| [Prerequisites](prerequisites.md) | Accounts, permissions, downloads, billing and placeholders |
| [Windows setup](windows-setup.md) | Install Git, Terraform and cloud CLI; authenticate; clone; plan and apply using PowerShell |
| [Linux setup](linux-setup.md) | Clean Ubuntu installation path, other distribution guidance, Bash authentication and deployment |
| [Architecture](architecture.md) | Subnets, routing, security boundaries and future compute integration |
| [Pricing](pricing.md) | Estimated VM/storage costs and resources outside the estimate |
| [Operations](operations.md) | Explain commands, inspect resources, future connectivity checks, state and teardown |
| [Troubleshooting](troubleshooting.md) | Resolve install, authentication, plan and network problems |
| [Validation](validation.md) | What was tested and what still requires a real cloud deployment |

Recommended order: prerequisites → your OS setup guide → architecture → operations. Read pricing before `apply`. No prior Git, Terraform or cloud CLI installation is assumed.
