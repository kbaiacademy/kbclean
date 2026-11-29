# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Owner rules (Guy) — read first

Guy owns this project, and **every change must be approved by Guy**.

- At the start of each session in this project, ask Guy whether any critical changes are needed before doing anything else.
- Confirm every important decision with Guy before acting. That covers technology or structure choices, content, contact details, deleting or rewriting code, anything touching `data/` and anything published or external. Propose first, then wait for his go-ahead.
- Never make changes on your own initiative. Do only what Guy asked, and flag any extra improvement as a suggestion instead of applying it.
- Communicate in French.

## Project

Showcase website for **KBClean**, a commercial cleaning company using non-toxic products. The brand is always written as one word, `KBClean`, never "KB Clean". Speech-to-text may render it as "Quebie Clean" or similar. All site content is in Québec French (`fr_CA`).

Plain static HTML/CSS/JS served by a small PowerShell server. There is no Node.js on the machine, and no build step, package manager, linter or test suite. Do not introduce a framework or build tooling unless Guy approves it. Choosing hosting and technology is deferred until go-live.

## Run

- `start.cmd` (double-click), or `powershell -ExecutionPolicy Bypass -File server.ps1 -Port 3000`, then open http://localhost:3000.
- The server only lives as long as its window. If the site "stops responding", the usual cause is that the server is no longer running, not broken code.
- Changes to `public/` are served immediately (refresh the page). Changes to `server.ps1` need a server restart.
- To verify changes at runtime (isolated copy on port 3099, Edge headless screenshots), use the project skill `.claude/skills/verify/SKILL.md`.

## Architecture

- **`server.ps1`**: `System.Net.HttpListener` on localhost.
  - `GET`/`HEAD` serve files from `public/`. It blocks path traversal, resolves extensionless URLs to `.html` (so `/confidentialite` serves `confidentialite.html`) and falls back to `404.html`. MIME types come from the `$Mime` table: add an entry there when introducing a new file type.
  - `POST /api/contact` takes JSON and validates it. On success it appends one row to `data/messages.csv` (UTF-8 BOM, `;`-separated, cells escaped against Excel formula injection). The hidden `website` field is a honeypot: when it is filled the server answers `ok` but saves nothing.
- **Contact form contract**: field names `name, company, email, phone, service, message, consent, website`. Validation is duplicated in `public/js/main.js` (client) and `Save-Message` in `server.ps1` (server): name ≥ 2 chars, email regex, message ≥ 5 chars, consent required. Change both together. Max lengths are also mirrored in the `maxlength` attributes in `index.html` and the `Clean` calls in `server.ps1`.
- **`public/index.html`**: single long page. Its sections are anchor targets (`#services`, `#approche`, `#secteurs`, `#difference`, `#equipe`, `#faq`, `#contact`). Icons come from an inline SVG sprite at the top of the body (`<symbol id="i-…">`, used via `<use href="#i-…"/>`); add new icons there. Photos are hot-linked from Unsplash.
- **`public/js/main.js`** (loaded only by `index.html`): footer year, header shadow, mobile menu, scroll-spy on nav links, `.reveal` fade-in via IntersectionObserver (`data-delay="1..3"` staggers), form submit.
- **`public/css/style.css`**: one stylesheet for all pages. Brand colours and tokens are in `:root`, taken from the logo. Breakpoints: 1080px (hamburger menu, 2-column grids), 920px (single-column hero/split), 640px (mobile). Elements with `.reveal` start invisible until JS adds `.is-visible`.
- `confidentialite.html` and `404.html` are standalone pages. They reuse `style.css` but not `main.js`.

## Gotchas

- Contact details are duplicated. The phone (`+1 240 320 4528`) appears in 4 places in `index.html`: the JSON-LD `telephone`, the "Appeler" button, the contact section and the footer. The email is in `index.html` and `confidentialite.html`. Update every occurrence. Still placeholders before go-live: service area (`À préciser` in the JSON-LD, "Votre région et ses environs" on the page), office hours and the email address.
- `data/messages.csv` holds real customer requests. Never write test submissions to it: test against an isolated copy (see the verify skill).
- Before go-live (from README): real team photos to replace the Unsplash images, and real testimonials or figures if the client has them.
