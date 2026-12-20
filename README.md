# Stagehand — production-ready Elixir/Phoenix appointment scheduling system starter

If you want a self-hosted appointment scheduling system without the vendor lock-in, **Stagehand** is ready to run. Built with Elixir/Phoenix and Apache-2.0-licensed, Stagehand ships complete — one clone, one install command. Stagehand is a Phoenix LiveView web application for theatre production teams. [Open Stagehand on cenius.ai](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix) to customise it without touching a line of Stagehand code.


[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE) ![Stack](https://img.shields.io/badge/Stack-Elixir%2FPhoenix-3b82f6) [![Built with cenius.ai](https://img.shields.io/badge/Built%20with-cenius.ai-8b5cf6)](https://cenius.ai)

[![Open in cenius.ai](https://img.shields.io/badge/▶%20Open%20%26%20edit%20in-cenius.ai-8b5cf6?style=for-the-badge)](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix)

> **▶ [Open & edit in cenius.ai](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix)** — one click to an editable workspace: describe changes in plain English, get an instant preview, one-click deploy and host. Modifications made on the platform come with full rebrand & relicense rights.

_Local clone? See [Quick start](#quick-start) below. cenius.ai is the zero-setup path._

## Demo

![Stagehand — appointment scheduling system](.github/media/poster.png)

![Stagehand demo — appointment scheduling system built with Elixir/Phoenix](.github/media/hero_flagship.gif)

▶ **[See it in action](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix)** — full demo on the project page · [MP4](.github/media/demo.mp4)

## Screenshots

<img src=".github/media/shot-1.png" width="32%" alt="Stagehand appointment scheduling system screenshot 1"/> <img src=".github/media/shot-2.png" width="32%" alt="Stagehand appointment scheduling system screenshot 2"/> <img src=".github/media/shot-3.png" width="32%" alt="Stagehand appointment scheduling system screenshot 3"/>

## Quick start

```bash
./install.sh   # installs dependencies + seeds demo data
```

See [`INSTALL.md`](INSTALL.md) for full setup and usage instructions.

## Architecture

`install.sh` takes care of packages and initial data in a single pass; nothing else is required before launching. The Elixir/Phoenix codebase (112 files) is self-contained — no external services needed to evaluate it. Top-level layout: `config/`, `lib/`, `priv/`, `test/`. For environment-specific setup, see [`INSTALL.md`](INSTALL.md).

## Features

- Email/password authentication
- Role-based access control
- Production CRUD
- Theatre prop inventory by production
- Scene cue sheets with lighting and sound cues
- Live GO run mode
- Rehearsal call times per cast member
- Role-aware dashboard
- Seeded demo workspace

## Usage guide

Sign in with the demo stage management account at <http://localhost:4000>:

```
cenius@cenius.ai / cenius
```

Cast accounts (`nadia@stagehand.dev` / `stagehand`) sign in to the same screen
and land on their own call sheet instead.

### 1. Dashboard

`/dashboard` adapts to the role you signed in with.

- **Stage management** gets four headline numbers (productions, props tracked,
  cues written, upcoming calls), the next rehearsals across every production with
  a link straight to each call sheet, the production list, prop status counts and
  the cue sheets that are ready to run.
- **Cast** gets their next call as a card (call time, rehearsal block, venue,
  location, notes), the full list of their upcoming calls, and the productions
  they are on with their role and character.

### 2. Productions

`/productions` lists every show with its venue, dates and status. The sticky bar
under the header filters by status (with live counts) and searches title,
playwright and venue; the filters live in the URL, so a refresh keeps your view.

_Full guide: [`USAGE.md`](USAGE.md)_

## FAQ

### How do I self-host Stagehand?

Everything you need ships in this repo: clone it, run `./install.sh` to install dependencies and seed demo data, then follow [`INSTALL.md`](INSTALL.md) to start it. No external services required.

### How do I customise Stagehand's branding?

Yes. The MIT license lets you remove the original branding and ship under your own name. For a guided approach, [remix it on cenius.ai](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix): you get a fresh build with full rebrand and relicense rights.

### Can I build a business on Stagehand?

The code is under the Apache-2.0 license, which allows commercial use without restriction. You can build, sell, and deploy it freely. Full text: [LICENSE](LICENSE).

### How is Stagehand built technically?

Elixir/Phoenix. The full source in this repository is exactly what the app runs. Highlights include email/password authentication.

### Can non-developers customise Stagehand?

[cenius.ai](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix) handles the implementation. Tell it what you want in everyday words, pick up the updated build. No coding needed.

## License & rebranding

Released under the [Apache License 2.0](LICENSE) (© 2026 Cenius AI) — free for personal and commercial use. The Cenius name/logo are trademarks (see NOTICE).

**Need a customized version?** [Remix this app on cenius.ai](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix) — modifications made on the platform come with **full rebrand & relicense rights** over your derivative.

## Built with cenius.ai

This entire application — code, design, seeded demo data — was generated on **[cenius.ai](https://cenius.ai)** from a plain-English description.

- 🚀 [Build your own app on cenius.ai](https://cenius.ai)
- 🎛️ [Remix Stagehand on the marketplace](https://cenius.ai/marketplace/p/stagehand?ref=gh&utm_campaign=stagehand-phoenix) — open it in a workspace, prompt for changes, and ship your own version.

More open-source apps: [the Cenius-ai catalog](https://github.com/Cenius-ai) · [showcase index](https://github.com/Cenius-ai/showcase)
