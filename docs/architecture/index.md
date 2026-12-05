# Architecture Diagrams

This folder contains Mermaid diagrams documenting the Yemen Real Estate Portal architecture.

## Files

| File | Description |
|------|-------------|
| `screen_flow.md` | GoRouter routes, shell tabs, auth redirects, deep links, back-button policy |
| `database_erd.md` | Supabase Postgres ERD + Hive CE / SharedPreferences local cache ERD |
| `class_diagram.md` | Domain models, repositories, Riverpod providers, services |
| `sequence_flows.md` | Auth flow, offline-first read/sync, core write/mutation, Sentry flow |

## Regeneration Triggers

Regenerate when any of these change:

- `lib/config/app_router.dart` — routes, ShellRoute, redirect guards, observers
- `pubspec.yaml` — dependencies (hive_ce, sentry_flutter, shared_preferences, supabase_flutter, go_router, flutter_riverpod)
- `lib/models/` — new fields or model classes
- `lib/repositories/` or `lib/providers/` — new query tables, providers, invalidation patterns
- `lib/services/local_cache_service.dart` — Hive box keys, TTL, max entries
- `supabase/migrations/` or `supabase/complete_setup.sql` — new tables, columns, constraints, RPCs, triggers

## Rendering

Each `.md` file contains fenced Mermaid blocks (`mermaid`). Render with any Mermaid-compatible viewer (VS Code Mermaid extension, Mermaid Live Editor, GitHub, etc.).

## CI

A CI job should re-generate these diagrams and fail if the committed output differs from the regenerated output (drift detection).
