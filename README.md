# Zay

**Your life, organized.**

Zay is a local-first personal productivity app built with Flutter. It brings notes, tasks, daily planning, habits, focus sessions, and optional AI-assisted scheduling into one mobile-first workspace.

## Features

- **Dashboard** — greeting, quick-add input (`/task`, `/event`, `/reminder`), daily priorities, today's summary, pinned notes, and quick stats.
- **Notes** — block-based note editor with a slash menu, task/event blocks, backlinks, pinning, archiving, and deletion.
- **Calendar** — monthly calendar view that surfaces event blocks created in notes.
- **Daily plan** — morning priorities, daily intention, evening review, and day completion.
- **Habits** — daily or weekly habits, completion history, streaks, and a recovered-streak option.
- **Focus timer** — Pomodoro-style timer with configurable work/break durations, daily focus goal, and session history.
- **Weekly schedule** — generates an AI time-blocking suggestion from open tasks when a Groq API key is configured.
- **Authentication** — optional Supabase email/password sign-in or sign-up; an offline guest mode is available without configuration.
- **Themes** — light, dark, and system appearance modes.
- **Local storage** — Isar database on the device for notes, tasks, plans, habits, timer sessions, and settings.

> **Project status:** early-stage. The Flashcards and Water Reminder screens are placeholders that currently say "coming soon." Full cloud sync and data export are represented in the data model/UI but are not yet wired to a backend.

## Tech stack

| Area | Technology |
|---|---|
| Framework | Flutter / Dart (`sdk: ^3.10.7`) |
| State management | Riverpod |
| Local database | Isar |
| Authentication | Supabase Auth (optional) |
| AI scheduling | Groq chat completions API (optional) |
| Notifications | `flutter_local_notifications` |
| Calendar UI | `table_calendar` |
| Charts | `fl_chart` |
| Other packages | `http`, `google_sign_in`, `googleapis`, `image_picker`, `file_picker`, `connectivity_plus`, `flutter_secure_storage` |

## Architecture

```text
lib/
├── main.dart                    # App bootstrap: Isar, env config, Supabase, ProviderScope
├── app.dart                     # Auth gate and bottom-navigation shell
├── core/
│   ├── auth/auth_provider.dart  # Supabase session state and offline guest login
│   ├── db/                      # Isar service and generated data models
│   ├── env/env_config.dart      # Loads env.json values with safe defaults
│   ├── sync/                    # Connectivity state
│   └── theme/                   # App themes and theme provider
└── features/
    ├── ai/                      # Groq integration
    ├── auth/                    # Login / sign-up screen
    ├── calendar/                # Google Calendar service layer
    ├── daily_plan/              # Morning plan and evening review
    ├── dashboard/               # Home dashboard and quick add
    ├── flashcards/              # Placeholder screen
    ├── focus/                   # Focus session timer
    ├── habits/                  # Habit tracking and streaks
    ├── notes/                   # Notes, block editor, backlinks
    ├── settings/                # Feature hub and preferences
    ├── tasks/                   # Calendar/tasks screen
    ├── timer/                   # Pomodoro timer and sessions
    ├── water/                   # Placeholder screen
    └── weekly_schedule/         # AI-generated weekly plan
```

### Startup flow

1. `IsarService` opens the local database and registers all collections.
2. `EnvConfig` loads optional values from `env.json`.
3. Supabase is initialized only when both `supabase_url` and `supabase_anon_key` are present.
4. `ZayApp` applies the saved theme and shows either the login screen or the main navigation shell based on auth state.
5. Choosing **Continue Offline** signs in as a local guest without requiring Supabase.

### Local data collections

`UserSettings`, `Category`, `Tag`, `ZayNote`, `Block`, `Habit`, `HabitLog`, `PomodoroSession`, `WaterLog`, `DailyPlan`, and `NoteLink`.

## Getting started

### Prerequisites

- Flutter SDK with Dart `^3.10.7`
- A configured device/emulator (Android or iOS is the primary mobile target)

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Create `env.json`

Create `env.json` in the project root before building. This file is listed as a Flutter asset and is ignored by Git, so it is not included in the repository. It must exist for the asset bundle to resolve.

```json
{
  "supabase_url": "",
  "supabase_anon_key": "",
  "groq_api_key": "",
  "groq_model": "mixtral-8x7b-32768",
  "wake_up_time": "05:00",
  "google_calendar_client_id": ""
}
```

- Leave Supabase fields empty to use **Continue Offline**.
- Leave the Groq key empty to disable AI schedule generation.
- Never commit `env.json` or real credentials.

### 3. Run the app

```bash
flutter run
```

### 4. Run tests and static analysis

```bash
flutter test
flutter analyze
```

### 5. Regenerate Isar code

If you change an Isar collection in `lib/core/db/collections/models.dart`, regenerate the generated schema file:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Configuration notes

- **Supabase:** enables email/password authentication and session persistence. Without it, local guest mode still works.
- **Groq:** used by the Weekly Schedule feature to suggest time blocks from open tasks. `groq_model` defaults to `mixtral-8x7b-32768`.
- **Google Calendar:** `CalendarSyncService` contains fetch and push helpers using `google_calendar_client_id`; the UI connection flow is not yet complete.
- **Wake-up time:** `wake_up_time` controls the dashboard greeting and when the daily-plan prompt appears (default `05:00`).

## Known limitations

- Cloud synchronization of local notes/tasks is not implemented yet; Isar remains the source of truth on-device.
- Export Data and Sync rows in Settings are UI placeholders.
- Flashcards and Water Reminder pages are placeholders.
- The app locks orientation to portrait.
