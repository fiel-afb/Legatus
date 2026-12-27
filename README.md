# Legatus

> A universal connector. Plug any external tool here, and the image sees it as an object

## Disclosure

**THE AUTHOR OF THIS REPOSITORY IS NOT A PROGRAMMER.**

This package was fully written by Claude (Anthropic's Claude Code)
under the author's direction. He chose what to port, how faithful to stay
and what to leave out, but he did not read the code. No human has ever
reviewed any part of the code.

AI-generated code can look correct and be subtly wrong.

**THIS SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND.
USE AT YOUR OWN RISK. NO SUPPORT.**

## What it does

Takes care of launching any external tool, delivering the code, waiting,
and bringing back the result as an object.

What it adds over calling the tool by hand:
- **Deadline** — if the tool hangs, it dies in N seconds (and its children die too)
- **Clean environment** — the tool does not see the image's secrets
- **Typed result** — value, printed output and error come back as separate fields
- **Registry** — the image knows which tools are installed, without a manual list

Each tool is a separate package that requires this one. The tool packages
(Python, C, Rust, Node, Lua, Shell, SQL, Nix) are not published yet.

## Prerequisites

Cuis Smalltalk 7.8. Requires [OSProcess](https://github.com/Cuis-Smalltalk/OSProcess) 1.37
and [UniWire](https://github.com/fiel-afb/UniWire).
Fallback without OSProcess: FFI (no deadline, no clean env; a warning in every response).

## Installation

From a Cuis image with the packages in the project directory:

```smalltalk
Feature require: 'Legatus'.
```

## License

MIT. See [LICENSE](LICENSE).
