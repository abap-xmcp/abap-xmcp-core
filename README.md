# abap-xmcp-core

Package `ZXMCP_CORE` of **XMCP**, a framework for writing
[Model Context Protocol](https://modelcontextprotocol.io) servers in ABAP
(MCP revision `2026-07-28`).

The core of XMCP: JSON, schema builder, the MCP protocol, base classes for servers,
errors and the server registry. It is written in ABAP for Cloud Development and uses
no other open-source project.

This is the **main repository** of XMCP. Every other package needs this one.

## Repositories

| Repository | Package | Content |
|------------|---------|---------|
| [abap-xmcp-core](https://github.com/abap-xmcp/abap-xmcp-core) | `ZXMCP_CORE` | Core (this repository) |
| [abap-xmcp-http](https://github.com/abap-xmcp/abap-xmcp-http) | `ZXMCP_HTTP` | HTTP service for ABAP Cloud |
| [abap-xmcp-icf](https://github.com/abap-xmcp/abap-xmcp-icf) | `ZXMCP_ICF` | Handler for a node in transaction SICF |
| [abap-xmcp-mcp2](https://github.com/abap-xmcp/abap-xmcp-mcp2) | `ZXMCP_MCP2` | Optional bridge to abap-ai/mcp2 |
| [abap-xmcp-rap](https://github.com/abap-xmcp/abap-xmcp-rap) | `ZXMCP_RAP` | OData V4 tunnel for UI5 callers |
| [abap-xmcp-admin](https://github.com/abap-xmcp/abap-xmcp-admin) | `ZXMCP_ADMIN` | Maintenance of the server registry |
| [abap-xmcp-demo](https://github.com/abap-xmcp/abap-xmcp-demo) | `ZXMCP_DEMO` | Example servers |
| [abap-xmcp-ktd](https://github.com/abap-xmcp/abap-xmcp-ktd) | `ZXMCP_KTD` | Knowledge Transfer Documents (planned) |

## Getting started

[docs/getting-started.md](docs/getting-started.md) goes from the installation to a first
call: a server as one class, its registration, the address, and a request with `curl`.

## Installation

Install the packages with [abapGit](https://abapgit.org), this one first. To reach a
server over HTTP, add `abap-xmcp-http` (ABAP Cloud) or `abap-xmcp-icf` (on-premise).

## Status

Early development; names and interfaces can still change.
No licence has been chosen yet.
