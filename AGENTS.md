# Project: Cozy Pixel RPG Life OS

## 1. Tech Stack & Targets
- **Framework:** Flutter (Dart, null-safe), targeting **Android** and **Windows Desktop** first, keeping all code **Web-compatible** (avoid `dart:io`-only assumptions in shared logic).
- **State Management & Routing:** `flutter_riverpod` + `go_router`.
- **Backend & Sync (Hybrid):**
  - **Cloud Firestore (`cloud_firestore`) + Firebase Auth (`firebase_auth`)** for all structured data with **offline persistence enabled** (`persistenceEnabled: true`).
  - **Google Drive API (`drive.file` / `appDataFolder`)** for file attachments (vaccine cards, medical PDFs, diary photos) and optional JSON backups.
- **Notifications:** `flutter_local_notifications` for appointments, birthdays, vaccine boosters, and daily reminders.

## 2. Architecture & Folder Structure
Use a strict **feature-first** structure with **Data -> Domain -> Presentation** separation so UI skills can iterate on widgets without touching database or sync logic:

lib/
  core/
    theme/          # Cozy Pixel RPG themes (Parchment Day & Tavern Night)
    widgets/        # Shared pixel cards, XP bars, sync-status gem indicator
    services/       # Firebase init, Google Drive attachment service, notifications
    rpg_engine/     # Central XP curve, leveling math, stat progression, Gold rules
  features/
    status/         # Age Status Bar, Character HUD, RPG stats, live health/mood snapshots
    diary/          # Daily Status, Daily Activity, 3件好事, 复盘, auto-pulled Completed Tasks
    health/         # Vaccine Record, Health Record, Body Status (BMI), Weight Tracking chart
    calendar/       # Unified timeline (Appointments, Birthdays, Tasks, Activities, Vaccines)
    tasks/          # Daily Tasks, Big Task -> Sub-tasks, Long-Term Goals/Aims, Bonus Reward Shop
    vault/          # Reserved for Phase 2 (Client-side E2EE Password Book)

## 3. UI & UX Contract
- Follow the active **UI skill** for Cozy Pixel / Retro RPG visual polish.
- Always set `FilterQuality.none` on pixel sprites/icons so scaling stays razor-sharp.
- Use pixel display fonts for headers, badges, levels, and HUD bars; use a clean readable sans-serif/mono font for dense text (Diary 复盘, Health notes, Calendar descriptions).
- **Responsive Breakpoints:**
  - **Mobile (`< 800px`):** Bottom navigation bar optimized for 1-tap Tasks, Quick Activity log, and Status HUD.
  - **PC / Desktop (`>= 800px`):** Collapsible left sidebar with persistent mini Character HUD and a two-column Diary & 复盘 workspace (Today's Completed Tasks shown beside the writing editor).
- Show a subtle sync status indicator (Synced / Offline queued) in the shell header.

## 4. Default RPG Stats (User-Customizable)
- `VIT` (Vitality): Physical health, Weight Tracking, Vaccine/Health Records, sleep.
- `WIS` (Wisdom): Diary, 复盘 (Daily Review), 3件好事 (Three Good Things).
- `INT` (Intelligence): Learning, coding, studying, mental work tasks.
- `STR` (Strength): Workouts, sports, physically demanding daily tasks.
- Keep stat definitions data-driven so users can rename or add custom stats (e.g., `CHA`) later.

## 5. Offline-First & Conflict-Safe Firestore Rules
All user data lives under `users/{uid}/...` with strict Firestore Security Rules (`request.auth.uid == uid`):
1. **Atomic Counters:** Always update `total_xp`, `gold`, and stat XP using `FieldValue.increment(delta)` — never overwrite totals with a client-calculated number.
2. **Append-Only Logs:** Every activity, 复盘 block, 3件好事 item, task completion, weight log, XP event, and reward redemption MUST be its own UUID document so offline edits on Mobile and PC merge without overwriting each other.
3. **Field-Level Updates:** On single-value metadata documents (e.g., `diary_days/{YYYY-MM-DD}` for `mood`, `energy`, `sleep_hours`), always use `.update()` / `SetOptions(merge: true)` on changed fields only.
4. **Soft Deletes:** Use `deleted_at` timestamps instead of hard deletes where appropriate so sync and undo stay safe.
5. **Windows Firestore Safety:** Never write empty-string (`""`) or `__reserved__` map keys to Firestore documents.

## 6. Firestore Collection Schema (`users/{uid}/...`)
- `profile/main`: `display_name`, `birthdate`, `avatar_id`, `total_xp`, `level`, `gold`, `current_streak`, `target_weight_kg`, `height_cm`
- `stats/{stat_key}` (`VIT`, `WIS`, `INT`, `STR`): `label`, `xp`, `level`
- `goals/{goal_id}`: `title`, `description`, `target_date`, `status`, `color_hex`, `created_at`
- `tasks/{task_id}`: `title`, `task_type` (`daily` | `one_off` | `big`), `goal_id?`, `parent_task_id?` (for sub-tasks), `difficulty` (1-5), `stat_key`, `xp_reward`, `gold_reward`, `due_date?`, `recurrence_rule?`, `is_completed`, `updated_at`
- `task_logs/{log_id}`: `task_id`, `task_title`, `completed_date` (`YYYY-MM-DD`), `completed_at`, `xp_awarded`, `gold_awarded`
- `reward_shop/{reward_id}`: `title`, `cost_gold`, `icon_id`, `is_active`
- `reward_redemptions/{id}`: `reward_id`, `reward_title`, `cost_gold`, `redeemed_at`
- `diary_days/{YYYY-MM-DD}`: `mood` (1-5), `energy` (1-5), `sleep_hours`, `updated_at`
- `diary_entries/{entry_id}`: `date` (`YYYY-MM-DD`), `entry_type` (`activity` | `review` | `good_thing`), `content`, `review_section?` (`went_well` | `improve` | `tomorrow`), `created_at`, `device_tag`
- `vaccine_records/{id}`: `vaccine_name`, `dose_number`, `date_taken`, `next_due_date?`, `clinic_notes`, `drive_file_id?`
- `health_records/{id}`: `title`, `category`, `record_date`, `notes`, `drive_file_id?`
- `weight_logs/{id}`: `weight_kg`, `body_fat_pct?`, `logged_at`
- `calendar_events/{id}`: `title`, `start_at`, `end_at?`, `event_type` (`appointment` | `birthday` | `vaccine` | `custom`), `is_recurring_yearly`, `birth_year?`, `notify_before_mins?`, `source_id?`, `color_hex`

## 7. Cross-Module Automation
- Completing a task or sub-task logs `task_logs`, increments `total_xp` / `stats/{stat_key}` / `gold`, and automatically appears in today's **Diary -> Completed Tasks**.
- Adding a **Vaccine Record** with `next_due_date` auto-creates/updates a linked `calendar_events` entry (`event_type: 'vaccine'`) and schedules a local notification.
- Completing all 3 **3件好事** or a **复盘** entry awards daily `WIS` XP + Gold (capped once per day per bonus type).
- Logging a **Weight** entry recalculates BMI on **Status** and awards `VIT` XP.