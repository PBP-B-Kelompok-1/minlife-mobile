# Weekly Challenge Flutter Module

## 1. Overview

Guests can read public challenges, including the current challenge, list, detail, and public submissions. Signed-in users can see whether they have submitted to a challenge. A manager can create, edit, and delete challenges when the corresponding Django capability permits it.

The API defines a manager by Django model permissions, not by a client-side role label. User-facing Indonesian strings are centralized in `challenge_strings.dart`.

## 2. Architecture

```text
lib/modules/weeklychallenge/
├── API_CONTRACT.md
├── README.md
├── challenge_strings.dart
├── routes.dart
├── models/
│   ├── challenge.dart
│   ├── challenge_badge.dart
│   ├── challenge_capabilities.dart
│   ├── challenge_page.dart
│   ├── challenge_submission.dart
│   └── challenge_task.dart
├── data/
├── state/
├── ui/
└── widgets/
```

The feature flow is `Screen -> Provider -> ApiService -> Django`. F1 supplies the data models. Later units add the API service, providers, screens, and widgets. Providers will be route-scoped and use the existing Provider package.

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
  "week_start": "2026-11-16",
  "week_end": "2026-11-22",
  "status": "open",
  "upvote_threshold": 2,
  "submission_count": 2,
  "badge": {
    "id": 4,
    "name": "Open challenge badge",
    "description": "Open challenge badge description",
    "icon_url": ""
  },
  "background": "Open challenge background",
  "description": "Open challenge description",
  "goal": "Open challenge goal",
  "created_by": {
    "id": "moderator-uuid",
    "username": "moderator-api-user"
  },
  "created_at": "2026-11-18T10:00:00+07:00",
  "current_day": 3,
  "has_submitted": false,
  "tasks": [
    {
      "id": 1,
      "day_number": 1,
      "date": "2026-11-16",
      "title": "Open challenge task 1",
      "description": "Task description 1"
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
  "created_at": "2026-11-17T09:30:00+07:00",
  "user": {
    "id": "user-uuid",
    "username": "submission-one"
  },
  "post": {
    "id": "post-uuid",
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

The current-challenge endpoint has no active-challenge body `{"detail": "No active challenge."}`. The API has no submission-create route; tagged post creation is handled through the Posts integration. See [API_CONTRACT.md](./API_CONTRACT.md) for all field rules, pagination, validation, and error responses.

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

## 5. Decisions

- Models use handwritten `fromJson` factories to match existing repository style and avoid code generation.
- The API service will use the existing Django session-cookie `CookieRequest` for reads and the `UsersApi` cookie-header pattern for methods it does not support.
- Provider with route-scoped `ChangeNotifier` state is the planned state approach; no state-management package is added.
- No response caching is planned, so refreshes reflect current challenge state and state handling remains straightforward.
- Date-only contract fields are parsed with `DateTime.parse`; timezone-aware timestamps are parsed the same way and retain their represented instant.
- Teaser-only omitted fields are nullable rather than assigned invented fallback values.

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

## 7. Notes for teammates

- The Posts owner must implement a real multipart create flow with title, content, tag UUIDs, and `challenge_image`; the image is required when the Weekly Challenge tag is present. The tag cannot be added or removed on edit.
- The post-create route should preselect the Weekly Challenge tag when opened from challenge screens. The current posts form is a mock and must not be changed by this module.
- Django changes must be manually pushed to PWS for writes to work. A 403 before the CSRF change is deployed is expected.
- Do not use `SessionUser.isModerator` as authorization. Use the capabilities endpoint.

## 8. Open questions

None currently known for F1. The supplied `challenge_strings.dart` provides the Indonesian copy needed for later UI work.

## 9. Status / handoff

- Branch: `wskv/weekly-challenge`.
- F1: complete; contract-driven models and focused model tests are in place.
- F2 is next. No service, provider, or screen work has started.
- Known issues: none identified in F1.

## 10. AI disclosure

Tools: GitHub Copilot agent.

AI-generated: model implementations, model tests, and this README.

Manual fixes by author: <fill in>
