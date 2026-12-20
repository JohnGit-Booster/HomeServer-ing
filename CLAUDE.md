# Rules for AI assistants (Claude and others) working in this repo

This repo is public. It must never contain the owner's private details.

- **Never write** real IP addresses (home network, Tailscale or IPv6), MAC addresses, network adapter IDs,
  hostnames, Wi-Fi names, usernames, people's names, email addresses, Tailscale account or network names,
  router models, passwords, API keys or tokens. Not in files, not in commit messages.
- **Use the placeholders** listed in README.md (`YOUR_SERVER_IP`, `homeserver`, `youruser`, `User1` ...).
  Public DNS servers (1.1.1.1, 9.9.9.9, 8.8.8.8), 0.0.0.0 and 127.0.0.1 are fine.
- **No** pictures, screenshots, PDFs, `.env` files or backups.
- **This folder is generated.** The owner's working copy is the folder above this one. Make changes there, then run
  `powershell -ExecutionPolicy Bypass -File tools\make-public.ps1` from that folder. It rebuilds this copy, swaps
  private values for placeholders, and refuses to finish if anything private is left.
- **Before every commit**, `bash .githooks/pre-commit --all` must print OK. The hook also runs on each commit
  (`git config core.hooksPath .githooks`).
- If you've seen real values elsewhere (chat, memory, the working folder), **don't copy them here**.
