# Agent Engineering Guidelines (ProfilEase)

## 1. Tooling & Token Efficiency
- **MCP First:** Prefer available MCP tools/servers before falling back to manual shell scripts or workarounds.
- **Optimize Token Usage:** Search/locate with targeted `grep`/`rg` before reading files; read only the relevant line ranges (avoid reading entire large files).
- **Minimal Comments:** Do not add unnecessary or obvious comments; only document non-obvious *why* decisions or public API contracts.

## 2. Latest Docs & Best Practices
- Always follow the latest official docs and current framework conventions (Angular 20+, Hono + Drizzle + Cloudflare D1, Flutter Material 3 / Cupertino).
- Avoid deprecated APIs or suppression pragmas—use modern platform alternatives.
- Keep code modular with small, single-purpose files and no duplicated logic.
- **Strict TypeScript Only:** Never use the `any` type; always use explicit interfaces, unions, or `unknown` with proper type narrowing.

## 3. Git, Commits & PR Policy
- **Commit Locally / Branch Safely:** Commit verified changes cleanly on feature branches.
- **No Unapproved PRs:** **Do NOT raise/open Pull Requests or merge/release without explicit human confirmation.**
- **Verify Before Reporting:** Run `npm test` / `npm run build` (web) and `flutter analyze` / `flutter test` (mobile) after final edits.
