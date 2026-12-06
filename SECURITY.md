# Security

## Rules

- Do not commit API keys, access tokens, passwords, private keys, or real environment files.
- Use OAuth, a secret manager, or environment-variable substitution for credentials.
- Keep only placeholders in `.env.example`.
- Agents must not read or edit real `.env` files or private-key files.
- Do not paste secrets into issues, logs, agent prompts, or review output.

## Previously exposed credential

An earlier public revision of this repository contained a Context7 credential. Treat it as compromised and revoke or rotate it in the Context7 dashboard. Removing a credential from the current file does not remove it from Git history.

History rewriting is intentionally not performed automatically by the installation or update scripts. If the credential must be removed from public history, coordinate a repository history rewrite after rotating it.

## Reporting

Do not publish a suspected secret in an issue. Rotate it first, then report the affected commit and file without including the secret value.
