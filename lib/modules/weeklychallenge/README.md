# Weekly Challenge Flutter Module

## 1. Overview

Guests can read public challenges, including the current challenge, list, detail, and public submissions. Signed-in users can see whether they have submitted to a challenge. A manager can create, edit, and delete challenges when the corresponding Django capability permits it.

The API defines a manager by Django model permissions, not by a client-side role label. User-facing Indonesian strings are centralized in `challenge_strings.dart`.

## 2. Architecture

```text
lib/modules/weeklychallenge/
├── API_CONTRACT.md
├── README.md
├── challenge_form_validators.dart
├── challenge_strings.dart
├── routes.dart
├── data/
│   └── challenge_api_service.dart
├── models/
│   ├── challenge.dart
│   ├── challenge_badge.dart
│   ├── challenge_capabilities.dart
│   ├── challenge_page.dart
│   ├── challenge_submission.dart
│   └── challenge_task.dart
├── state/
│   ├── challenge_detail_provider.dart
│   ├── challenge_form_provider.dart
│   ├── challenge_list_provider.dart
│   ├── challenge_provider_status.dart
│   └── current_challenge_provider.dart
├── ui/
│   ├── challenge_detail_page.dart
│   ├── challenge_form_page.dart
│   ├── challenge_list_page.dart
│   └── current_challenge_page.dart
└── widgets/
    ├── badge_tile.dart
    ├── challenge_card.dart
    ├── challenge_status_chip.dart
    ├── empty_state.dart
    ├── error_state.dart
    ├── loading_indicator.dart
    ├── submission_tile.dart
    └── task_timeline.dart
```

Focused automated coverage lives in `test/modules/weeklychallenge/`: `models_test.dart`, `service_error_test.dart`, `providers_test.dart`, and widget tests for the current, list, form, and detail screens.

The feature flow is `Screen -> Provider -> ApiService -> Django`. F1 supplies data models, F2 the API service and localized exceptions, F3 state providers, F4a-F4c current/list/detail screens, and F5 the moderator create/edit form and delete flow. Providers are route-scoped with the existing Provider package. Screens do not make HTTP requests directly.

## 3. API used

The base prefix is `/api/v1/challenges/`. Reads are public. Authenticated writes use the Django session cookie and are authorized by Django model permissions.

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/api/v1/challenges/` | Paginated challenge list; accepts status, query, and pagination parameters |
| POST | `/api/v1/challenges/` | Create challenge and tasks; requires `add_challenge` |
| GET | `/api/v1/challenges/current/` | Current challenge or 404 |
| GET | `/api/v1/challenges/capabilities/` | Current user's create/change/delete capabilities |
| GET | `/api/v1/challenges/<id>/` | Challenge detail |
| PUT/PATCH | `/api/v1/challenges/<id>/` | Replace or partially update a challenge; requires `change_challenge` |
| DELETE | `/api/v1/challenges/<id>/` | Delete a challenge; requires `delete_challenge` |
| GET | `/api/v1/challenges/<id>/submissions/` | Paginated submissions; `sort=score` or `sort=newest` |

Both list and submissions use this pagination wrapper:

Example values below are illustrative; field names, types and nullability follow API_CONTRACT.md.

```json
{
  "count": 1,
  "next": null,
  "previous": null,
  "results": []
}
```

Ordinary list item:

```json
{
  "id": 1,
  "title": "Digital reset",
  "week_start": "2026-11-16",
  "week_end": "2026-11-22",
  "status": "open",
  "upvote_threshold": 10,
  "submission_count": 3,
  "badge": {
    "id": 4,
    "name": "Digital reset Badge",
    "description": "Selesaikan challenge: Digital reset",
    "icon_url": ""
  }
}
```

Teaser list item (upcoming challenge hidden from a non-manager):

```json
{
  "id": 2,
  "title": "Future reset",
  "week_start": "2026-11-23",
  "status": "upcoming",
  "is_teaser": true
}
```

Full detail and current-challenge reads use the detail shape. A shortened example:

```json
{
  "id": 1,
  "title": "Open challenge",
  "week_start": "<today minus 2 days, YYYY-MM-DD>",
  "week_end": "<today plus 4 days, YYYY-MM-DD>",
  "status": "open",
  "upvote_threshold": 2,
  "submission_count": 2,
  "badge": {
    "id": "<badge id>",
    "name": "Open challenge badge",
    "description": "<badge description>",
    "icon_url": ""
  },
  "background": "Open challenge background",
  "description": "Open challenge description",
  "goal": "Open challenge goal",
  "created_by": {
    "id": "<moderator UUID>",
    "username": "moderator-api-user"
  },
  "created_at": "<ISO-8601 datetime with timezone>",
  "current_day": 3,
  "has_submitted": false,
  "tasks": [
    {
      "id": "<task id>",
      "day_number": 1,
      "date": "<week_start, YYYY-MM-DD>",
      "title": "Open challenge task 1",
      "description": "Task description 1"
    },
    {
      "id": "<task id>",
      "day_number": 2,
      "date": "<week_start plus 1 day, YYYY-MM-DD>",
      "title": "Open challenge task 2",
      "description": "Task description 2"
    },
    {
      "id": "<task id>",
      "day_number": 3,
      "date": "<week_start plus 2 days, YYYY-MM-DD>",
      "title": "Open challenge task 3",
      "description": "Task description 3"
    }
  ],
  "is_teaser": false
}
```

The capabilities endpoint returns:

```json
{
  "can_create": false,
  "can_change": false,
  "can_delete": false
}
```

A submission item is:

```json
{
  "id": 1,
  "score": 2,
  "created_at": "<ISO-8601 datetime with timezone>",
  "user": {
    "id": "<user UUID>",
    "username": "submission-one"
  },
  "post": {
    "id": "<post UUID>",
    "title": "First submission",
    "image_url": "http://localhost/media/challenge_images/first.jpg"
  }
}
```

A create request uses the writable fields below (sample values follow the contract):

```json
{
  "title": "Digital reset",
  "background": "A short context",
  "description": "What to do",
  "goal": "What participants should achieve",
  "upvote_threshold": 10,
  "week_start": "2027-03-19",
  "tasks": [
    {
      "day_number": 1,
      "title": "Clear one drawer",
      "description": "Keep only useful items."
    }
  ]
}
```

When there is no active challenge, GET /api/v1/challenges/current/ returns 404 with {"detail": "No active challenge."}.

## 4. Run and test

`ApiClient` reads its base URL from the `API_BASE_URL` compile-time define and defaults to the deployed PWS URL. To use another backend, pass `--dart-define=API_BASE_URL=<API base URL>` to `flutter run`; supply the local API base URL when testing against a local backend.

Run the model tests:

```powershell
flutter test test/modules/weeklychallenge/models_test.dart
```

Run repository checks:

```powershell
flutter analyze
flutter test
```

Run Weekly Challenge provider tests:

```powershell
flutter test test/modules/weeklychallenge/providers_test.dart
```

## 5. Decisions

- Models use handwritten `fromJson` factories to match existing repository style and avoid code generation.
- The API service uses the existing Django session-cookie `CookieRequest` for reads and the `UsersApi` cookie-header pattern for methods it does not support.
- List and detail state use constructor-injected `ChallengeApiService` and `ChangeNotifier`; no state-management package is added.
- No response caching is planned, so refreshes reflect current challenge state and state handling remains straightforward.
- Date-only contract fields are parsed with `DateTime.parse`; timezone-aware timestamps are parsed the same way and retain their represented instant.
- Teaser-only omitted fields are nullable rather than assigned invented fallback values.
- Upcoming tasks are never inferred or rendered as locked placeholders; detail responses include only tasks visible to the requester.

## 6. Journal

### F1 - Contract-driven challenge models

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add challenge models`

Files changed for F1:

- `lib/modules/weeklychallenge/challenge_strings.dart` (provided by the author; read and used without modification)
- `lib/modules/weeklychallenge/models/challenge.dart`
- `lib/modules/weeklychallenge/models/challenge_badge.dart`
- `lib/modules/weeklychallenge/models/challenge_capabilities.dart`
- `lib/modules/weeklychallenge/models/challenge_page.dart`
- `lib/modules/weeklychallenge/models/challenge_submission.dart`
- `lib/modules/weeklychallenge/models/challenge_task.dart`
- `test/modules/weeklychallenge/models_test.dart`
- `lib/modules/weeklychallenge/README.md`

What and why: Added handwritten models for teasers, full challenge responses, badges, tasks, capabilities, pagination, and submissions. Tests cover omitted teaser fields, ordinary list items, an empty badge icon URL, null `current_day`, date parsing, capabilities, and nested submission data.

How to verify: `flutter analyze` and `flutter test`.

### F2 - Challenge API service and error mapping

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add challenge API service`

Files changed:

- `lib/modules/weeklychallenge/data/challenge_api_service.dart`
- `test/modules/weeklychallenge/service_error_test.dart`
- `lib/modules/weeklychallenge/README.md`

What and why: Added contract-path GET methods and POST/PUT/PATCH/DELETE writes with session-cookie headers. HTTP failures are converted to `ChallengeApiException` with `ChallengeStrings` messages; 400 field errors retain nested task errors, and empty successful write responses are not JSON-decoded. The current-challenge endpoint's specific no-active 404 returns `null`. Pure helper tests cover status, field, detail, malformed-body, network error mappings, and the empty current-challenge result. The README detail example was corrected to preserve the contract's placeholder values.

How to verify: `flutter analyze` and `flutter test` (both passed; 22 tests).

### F3 - Challenge list and detail providers

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add challenge state providers`

Files changed:

- `lib/modules/weeklychallenge/state/challenge_detail_provider.dart`
- `lib/modules/weeklychallenge/state/challenge_list_provider.dart`
- `lib/modules/weeklychallenge/state/challenge_provider_status.dart`
- `lib/modules/weeklychallenge/data/challenge_api_service.dart` (F2 correction: no active current challenge returns `null`)
- `test/modules/weeklychallenge/providers_test.dart`
- `test/modules/weeklychallenge/service_error_test.dart` (F2 regression test)
- `lib/modules/weeklychallenge/README.md`

What and why: Added list state with status filtering, a 400 ms debounced search, pagination, refresh, capabilities, and stale-response protection. Added detail, submissions sorting, capabilities, refresh, and independent delete state. Fake service tests cover successful, failed, and empty loads, filtering, debounce, pagination, stale responses, sort changes, and delete outcomes.

How to verify: `dart format` on the changed Dart files, `flutter analyze`, and `flutter test` (all passed).

### F4a - Current challenge screen

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add current challenge screen`

Files changed:

- `lib/modules/weeklychallenge/state/current_challenge_provider.dart`
- `lib/modules/weeklychallenge/ui/current_challenge_page.dart`
- `lib/modules/weeklychallenge/widgets/badge_tile.dart`
- `lib/modules/weeklychallenge/widgets/challenge_status_chip.dart`
- `lib/modules/weeklychallenge/widgets/empty_state.dart`
- `lib/modules/weeklychallenge/widgets/error_state.dart`
- `lib/modules/weeklychallenge/widgets/loading_indicator.dart`
- `lib/modules/weeklychallenge/widgets/submission_tile.dart`
- `lib/modules/weeklychallenge/widgets/task_timeline.dart`
- `test/modules/weeklychallenge/current_challenge_page_test.dart`
- `lib/modules/weeklychallenge/routes.dart` (current-challenge route applied by the author)
- `lib/modules/weeklychallenge/README.md`

What and why: Added current-challenge state, an empty-state result for no active challenge, a three-submission score preview, capability loading, and the responsive current-challenge screen with reusable presentation widgets. Widget tests cover loading, error/retry, empty, success, and narrow-width layout. The author applied the current-challenge route.

How to verify: `dart format` on the changed Dart files, `flutter analyze`, and `flutter test`.

### F4b - Challenge list screen

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add challenge list screen`

Files changed:

- `lib/modules/weeklychallenge/ui/challenge_list_page.dart`
- `lib/modules/weeklychallenge/widgets/challenge_card.dart`
- `test/modules/weeklychallenge/challenge_list_page_test.dart`
- `lib/modules/weeklychallenge/routes.dart` (challenge-list route applied by the author)
- `lib/modules/weeklychallenge/README.md`

What and why: Added status filter chips, provider-debounced search, refresh, load-more progress, regular challenge cards, and non-tappable teaser cards. Create and edit actions are shown only when the capability response allows them. The `challenge-list` route is applied by the author.

How to verify: `dart format` on the changed Dart files; `flutter analyze` and `flutter test` passed.

### F5 - Moderator create and edit form

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add moderator challenge form`

Files changed:

- `lib/modules/weeklychallenge/challenge_form_validators.dart`
- `lib/modules/weeklychallenge/state/challenge_form_provider.dart`
- `lib/modules/weeklychallenge/ui/challenge_form_page.dart`
- `lib/modules/weeklychallenge/ui/challenge_list_page.dart`
- `lib/modules/weeklychallenge/widgets/challenge_card.dart`
- `test/modules/weeklychallenge/challenge_form_validators_test.dart`
- `test/modules/weeklychallenge/challenge_form_provider_test.dart`
- `test/modules/weeklychallenge/challenge_form_page_test.dart`
- `test/modules/weeklychallenge/challenge_list_page_test.dart`
- `lib/modules/weeklychallenge/README.md`
- `lib/modules/weeklychallenge/routes.dart` (form routes supplied for the author to apply)

What and why: Added a single create/edit form backed by a provider, complete POST/PUT payloads, edit loading, task add/remove/restore controls, pure client validation, server field errors, busy-submit handling, and login navigation after an authentication failure for a logged-out session. The list now exposes create/edit actions from capabilities and refreshes after a successful return. Validation follows the API contract: title and task-title limits, threshold minimum, valid date-only syntax, unique task days, and at most seven tasks; task descriptions may be blank and past start dates are allowed.

How to verify: `dart format lib/modules/weeklychallenge test/modules/weeklychallenge`, `flutter analyze`, and `flutter test` (results recorded at this checkpoint).

### F4c - Challenge detail screen

Date: 2026-12-09

Suggested commit message: `feat(weeklychallenge): add challenge detail screen`

Files changed:

- `lib/modules/weeklychallenge/challenge_strings.dart`
- `lib/modules/weeklychallenge/state/challenge_detail_provider.dart`
- `lib/modules/weeklychallenge/ui/challenge_detail_page.dart`
- `test/modules/weeklychallenge/challenge_detail_page_test.dart`
- `test/modules/weeklychallenge/providers_test.dart`
- `lib/modules/weeklychallenge/routes.dart` (challenge-detail route applied by the author)
- `lib/modules/weeklychallenge/README.md`

What and why: Added challenge header, background and description, goal, badge threshold, revealed tasks only, the daily task reveal note, and a sortable paginated leaderboard with links to posts. Teaser details render as not found. Edit and delete actions follow the separate change/delete capability flags; deletion asks for confirmation and returns `true` after success.

How to verify: `dart format lib/modules/weeklychallenge test/modules/weeklychallenge` (36 files; 1 changed), `flutter analyze` (no issues), and `flutter test` (all 68 tests passed).

### F6 - Polish, QA notes, and README

Date: 2026-12-09

Suggested commit message: `docs(weeklychallenge): finalize module handoff`

Files changed:

- `lib/modules/weeklychallenge/README.md`
- `lib/modules/weeklychallenge/ui/challenge_detail_page.dart`
- `lib/modules/weeklychallenge/ui/challenge_form_page.dart`
- `lib/modules/weeklychallenge/ui/challenge_list_page.dart`
- `lib/modules/weeklychallenge/ui/current_challenge_page.dart`
- `lib/modules/weeklychallenge/widgets/task_timeline.dart`
- `test/modules/weeklychallenge/challenge_detail_page_test.dart`
- `test/modules/weeklychallenge/current_challenge_page_test.dart`

What and why: Updated the architecture and handoff documentation, recorded the author's successful PWS role-based smoke test, disclosed the AI tools, and added a DoD checklist. The current timeline now renders only API-revealed tasks. The detail screen shows submission count, and list/detail/current screens expose capability-load errors with retry. Added narrow-width detail coverage and a regression assertion against locked task placeholders.

How to verify: `dart format lib/modules/weeklychallenge test/modules/weeklychallenge` (36 files; 1 changed), `flutter analyze` (no issues), and `flutter test` (all 69 tests passed; author ran the commands).

## 7. Notes for teammates

- The Posts owner must implement a real multipart create flow with title, content, tag UUIDs, and `challenge_image`; the image is required when the Weekly Challenge tag is present. The tag cannot be added or removed on edit.
- The post-create route should preselect the Weekly Challenge tag when opened from challenge screens. The current posts form is a mock and must not be changed by this module.
- Django changes must be manually pushed to PWS for writes to work. A 403 before the CSRF change is deployed is expected.
- Do not use `SessionUser.isModerator` as authorization. Use the capabilities endpoint.

## 8. Open questions

- CookieRequest's GET method decodes JSON but does not expose the HTTP status. The current-challenge endpoint's JSON `{"detail": "No active challenge."}` is handled as `null`; an empty 404 response from the upcoming-submissions endpoint still becomes a decode failure and is mapped to the generic Indonesian API error rather than being identified as a 404.

## 9. Status / handoff

- Branch: `wskv/weekly-challenge`.
- F1: complete; contract-driven models and focused model tests are in place.
- F2: complete; challenge HTTP service, localized exceptions, and parser tests are in place.
- F3: complete; list and detail providers and fake-service tests are in place.
- F4a: complete; the author applied the current-challenge route.
- F4b: complete; the author applied the `challenge-list` route.
- F5: code complete; moderator CRUD passed the author's manual PWS smoke test.
- F4c: complete; detail screen, revealed-task behavior, provider pagination, route, and widget tests are in place (68 tests passed before F6 edits).
- F6: complete; post-polish formatting completed, `flutter analyze` is clean, and all 69 tests pass.
- Optional F7 in-app submission is not implemented; the Posts module still needs a real multipart create flow and Weekly Challenge tag preselection.
- Known limitation: CookieRequest does not expose GET status codes, so an empty-body submissions 404 cannot be distinguished from malformed JSON.

## 10. AI disclosure

Tools: GitHub Copilot, Claude, and OpenAI Codex.

AI-generated: Weekly Challenge models, API service, providers, screens, widgets, tests, and README content. The author reviewed the changes and reported successful PWS smoke tests.

Manual fixes by author: <fill in>

## 11. Definition of Done

- [x] Moderator create, read, update, and delete flows; public read views.
- [x] Loading, success, error/retry, and empty states are represented across screens and data sections.
- [x] Route-scoped Provider state; API calls remain in `ChallengeApiService`.
- [x] Client validation, save feedback, delete confirmation, and action feedback.
- [x] Debounced search and paginated challenge/submission lists.
- [x] Moderator controls use API capabilities; Indonesian messages cover API, permission, not-found, validation, and network errors.
- [x] Narrow-width widget coverage and a keyboard-safe scrolling form are present.
- [x] Author reports moderator CRUD and guest/regular-user read smoke tests passed on PWS.
- [x] Post-F6 `dart format`, `flutter analyze`, and `flutter test` pass (36 files formatted, 0 analyzer issues, 69 tests passed).
- [x] README journal/status updated through F6; live verification is recorded as reported by the author.
