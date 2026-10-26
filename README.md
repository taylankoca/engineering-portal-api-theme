# Engineering Portal API Theme

October CMS **1.x** theme that exposes JSON REST endpoints for `engineering-portal-api.livstag.com`.  
The Next.js demo (`engineering-portal-demo.livstag.com`) consumes these APIs. The brochure is `engineering-portal.livstag.com`.

This theme has **no frontend UI** — only CMS pages under `pages/api/` that return JSON.

Runtime version is **`3.4.0`** (`alterApiVersion()` in `layouts/api.htm`, also `GET /` and `GET /api/system/health`).

## Requirements

- October CMS 1.x
- PHP 7.4+ (8.x recommended)
- Livstag plugins: `UserManager`, `ProjectManager`, `FormManager`, `EventManager`. `VehicleManager` is required for `/api/vehicles` (otherwise that page returns 503).
- Lcobucci JWT (via October/Laravel dependencies; `JWT_SECRET` / `JWT_TTL` from the October app `.env`)

## Install

Copy this folder to `themes/engineering-portal-api-theme/` and activate it in **Settings → Front-end theme**.

Ensure Livstag plugins are installed and migrations have run.

## October CMS 1.x notes

- Shared API helpers live in **`layouts/api.htm`** (JWT, CORS, JSON responses).
- Each API page sets **`layout = "api"`** and calls layout helpers via `$this['api']->alterApi…()`.
- Layout `onBeforePageStart()` exposes the layout code object as `$this['api']` (OC1 does not delegate `$this->alterApi…()` from page to layout).
- Trailing URL parameters may be optional, so one page can serve a whole resource tree. Parameters *in the middle* of a URL cannot be optional.

## Structure

The whole API is **11 pages** under `pages/api/` plus `home.htm`. Each page owns a root and resolves every detail through sub-paths of that root.

```
engineering-portal-api-theme/
├── layouts/
│   └── api.htm            # Shared API helpers + empty markup
├── pages/
│   ├── home.htm           # GET / — API index
│   └── api/               # REST endpoints (layout = "api")
│       ├── auth.htm       # /api/auth       — session, login, refresh, onboarding
│       ├── dashboard.htm  # /api/dashboard  — summary, activity, charts, widgets
│       ├── projects.htm   # /api/projects   — projects + every sub-resource + rollups
│       ├── users.htm      # /api/users      — people, invite, password
│       ├── units.htm      # /api/units      — org chart and unit members
│       ├── inventory.htm  # /api/inventory  — assets
│       ├── forms.htm      # /api/forms      — forms, submissions, archive, PDF, Excel
│       ├── calendar.htm   # /api/calendar   — EventManager layers and events
│       ├── vehicles.htm   # /api/vehicles   — fleet and reservations
│       ├── settings.htm   # /api/settings   — profile, password, preferences, notifications, feedback
│       └── system.htm     # /api/system     — health, search, audit
├── swagger.yaml
└── test-api.sh
```

| Page | Root | Auth | Sub-paths |
|------|------|------|-----------|
| `home.htm` | `/` | — | — |
| `auth.htm` | `/api/auth` | mixed | `login`, `refresh`, `onboarding`, `onboarding/skip` |
| `dashboard.htm` | `/api/dashboard` | JWT | *(summary)*, `activity`, `charts`, `all`, `widgets` |
| `projects.htm` | `/api/projects` | JWT | see below |
| `users.htm` | `/api/users` | JWT | `:id`, `invite`, `password` |
| `units.htm` | `/api/units` | JWT | `:id`, `:id/members`, `:id/members/:user_id` |
| `inventory.htm` | `/api/inventory` | JWT | `:id` |
| `forms.htm` | `/api/forms` | JWT | `:code`, `:code/assign`, `submissions`, `submissions/export`, `submissions/:id`, `submissions/:id/pdf` |
| `calendar.htm` | `/api/calendar` | JWT | `layers`, `events`, `events/:id` |
| `vehicles.htm` | `/api/vehicles` | JWT | `:id`, `calendar`, `reservations`, `reservations/:id`, `reservations/:id/cancel` |
| `settings.htm` | `/api/settings` | JWT | `profile`, `password`, `preferences`, `feedback`, `notifications…` |
| `system.htm` | `/api/system` | mixed | *(empty → health)*, `health` *(open)*, `search`, `audit`, `request-logs` *(yalnızca BT)* |

Unauthenticated endpoints: `GET /`, `GET /api/system`, `GET /api/system/health`, `POST /api/auth/login`, and CORS `OPTIONS`. Everything else requires `Authorization: Bearer {access_token}`.

`POST /api/system/webhooks/incoming` exists only to reject writes with **405** — yazışma API üzerinden oluşturulamaz.

## The projects service

`pages/api/projects.htm` serves **every** `/api/projects…` route from a single
page. Its URL pattern is

```ini
url = "/api/projects/:id?/:resource?/:resource_id?/:action?"
```

and `onStart()` dispatches on `resource` / `action`. Adding a sub-resource means
adding a `case` to that switch, not a new page.

| Path | Methods | Notes |
|------|---------|-------|
| `/api/projects` | GET, POST | List (`?id=`, `?include=communications`) / create |
| `/api/projects/:id` | GET, PUT, PATCH, DELETE | Write + delete require project admin |
| `/api/projects/:id/comments` | GET, POST | `mention_user_ids` tags project members |
| `/api/projects/:id/comments/:comment_id` | GET, PATCH, DELETE | Author or project admin |
| `/api/projects/:id/members` | GET, POST | **Add requires project admin** |
| `/api/projects/:id/members/:member_id` | GET, PATCH, DELETE | **Requires project admin** |
| `/api/projects/:id/files` | GET, POST | Upload is `multipart/form-data` |
| `/api/projects/:id/files/:file_id` | GET, PATCH, DELETE | Uploader or project admin |
| `/api/projects/:id/files/:file_id/versions` | POST | Replaces current file, archives the previous one |
| `/api/projects/:id/worklogs` | GET, POST | Hours for pursantaj; other users need admin |
| `/api/projects/:id/worklogs/:worklog_id` | GET, PATCH, DELETE | Owner or project admin |
| `/api/projects/:id/history` | GET, POST | Activity feed |
| `/api/projects/:id/history/:history_id` | GET, PATCH, DELETE | Author or project admin |
| `/api/projects/:id/subcontractors` | GET, POST | **Attach requires project admin** |
| `/api/projects/:id/subcontractors/:subcontractor_id` | GET, DELETE | **Detach requires project admin** |
| `/api/projects/:id/communications` | GET | **Read only** |
| `/api/projects/:id/communications/:communication_id` | GET | **Read only** |
| `/api/projects/:id/tasklists` | GET, POST | `?include=tasks` embeds tasks |
| `/api/projects/:id/tasklists/:tasklist_id` | GET, PATCH, DELETE | Delete cascades to its tasks |
| `/api/projects/:id/tasks` | GET, POST | Filter with `?tasklist_id=`, `?status=` |
| `/api/projects/:id/tasks/:task_id` | GET, PATCH, PUT, DELETE | Deadline syncs a calendar event |
| `/api/projects/:id/tasks/:task_id/complete` | POST | `note` → `complete_note` |
| `/api/projects/:id/tasks/:task_id/cancel` | POST | `note` zorunlu → `cancel_note` + yorum |
| `/api/projects/:id/tasks/:task_id/reopen` | POST | `note` zorunlu → `reopen_note` + yorum |
| `/api/projects/:id/tasks/:task_id/comments` | GET, POST | |
| `/api/projects/:id/work-plan` | GET, POST, PUT, PATCH, DELETE | Flat view over the same tasklists/tasks; `status` uses the same outbound map as `/tasks` |

Visibility rules: project membership is required throughout; `is_private` files
and communications are limited to project admins.

`alterApiUserIsOrgAdmin` is permission/`manage_units`/`org_admin` or unit-pivot admin. A **project** admin is not an org admin.

### Cross-project rollups

The portal's flat Files / Tasks / Yazışmalar / Taşeronlar / Çalışma Kayıtları screens span every project the caller can see. A **non-numeric** first segment means "all my projects" instead of one.

| Path | Methods | Notes |
|------|---------|-------|
| `/api/projects/files` | GET, POST | `?project_id=` narrows the list; POST needs `project_id`, `title`/`name`, `file`, and `note` |
| `/api/projects/files/:file_id` | GET, PATCH, DELETE | Uploader or project admin |
| `/api/projects/files/:file_id/download` | GET | Latest version by default; `?version=N` for an older one |
| `/api/projects/files/:file_id/versions` | POST | Requires `note`; archives the previous file on disk |
| `/api/projects/tasks` | GET, POST | `?project_id=`, `?scope=management\|assigned_management`. POST without project creates a management task (management only) |
| `/api/projects/tasks/:task_id` | GET, PATCH, PUT, DELETE | Management tasks (`tasklist_id` null) support DELETE for management users |
| `/api/projects/tasks/:task_id/complete` \| `/cancel` \| `/reopen` | POST | Same notes as the project-scoped actions |
| `/api/projects/tasks/:task_id/comments` | GET, POST | |
| `/api/projects/communications` | GET | Read only. POST → 405 |
| `/api/projects/communications/:communication_id` | GET, PUT, PATCH | Existing letters may be updated; **create is impossible** |
| `/api/projects/communications/:communication_id/download` | GET | Main letter file; `?attachment=0` for extras |
| `/api/projects/communications/:communication_id/regenerate-summary` | POST | Backend/AI queue only; not used by the portal UI |
| `/api/projects/subcontractors` | GET, POST | Company directory, independent of projects |
| `/api/projects/subcontractors/:subcontractor_id` | GET, PATCH, DELETE | Delete is refused while project links exist |
| `/api/projects/worklogs` | GET | `?project_id=`, `?q=`. Trailing id (`/worklogs/123`) is **404** |

Because a project id is always numeric, `/api/projects/12/files` (one project)
and `/api/projects/files` (all projects) never collide.

Yazışma **hiçbir API ucundan oluşturulamaz** (proje kapsamı, global döküm ve webhook dahil).

## Endpoints

See `swagger.yaml` for request/response schemas. `layouts/api.htm` `alterApiEndpoints()` is the same list returned by `GET /`.

```bash
./test-api.sh
```
