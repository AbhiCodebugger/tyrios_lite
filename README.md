# TYRIOS Field Sales Lite

A small offline-capable CRM for field sales reps, built with Flutter in a Melos monorepo. Reps visit retail customers in areas with patchy coverage, so leads can be listed, created and edited with no network. Changes are queued on the device and sent when the connection returns.

Two roles exist:

- **Sales Rep** sees and edits only their own leads.
- **Sales Manager** sees the whole team's leads and is the only role that can mark a lead **Won** or **Lost**.

## Contents

1. [Features](#features)
2. [Getting started](#getting-started)
3. [Repository layout](#repository-layout)
4. [Architecture](#architecture)
5. [Auth and token refresh](#auth-and-token-refresh)
6. [Offline and sync](#offline-and-sync)
7. [Conflict strategy (409)](#conflict-strategy-409)
8. [Role-based access](#role-based-access)
9. [Mock API](#mock-api)
10. [Flavours](#flavours)
11. [Testing](#testing)
12. [Assumptions and deviations](#assumptions-and-deviations)
13. [Known limitations](#known-limitations)

## Features

| ID | Feature | Summary |
|----|---------|---------|
| F1 | Login and session | Email and password login. Tokens are kept in secure storage and the session survives an app restart. Logout clears tokens and cached data. |
| F2 | Lead list | Paginated (20 per page), pull-to-refresh, search by name. Works offline from the Hive cache with an "Offline" banner. Loading, empty and error states are handled. |
| F3 | Create and edit lead | Form with validation (name, company, Indian mobile phone, status). Works offline. Changes are queued and synced when the network returns. |
| F4 | Role-based access | Role comes from the JWT `role` claim. Only managers can set Won or Lost, enforced in the data layer and also reflected in the UI. |

## Getting started

Requirements: Flutter with Dart 3.9 or newer, and Melos 8 (`dart pub global activate melos`, or use the dev dependency with `dart run melos`).

```bash
# from the repository root
dart pub get          # resolves the whole workspace at once
melos run lint        # flutter analyze in every package
melos run unit        # flutter test in every package that has a test/ folder
```

Run the app (Android):

```bash
cd apps/field_sales
flutter run --flavor dev  -t lib/main_dev.dart
flutter run --flavor prod -t lib/main_prod.dart
```

### Test accounts

All accounts use the password `Pass@123`.

| Email | Role | Sees |
|-------|------|------|
| `rep1@tyrios.test` | Rep | their 15 leads |
| `rep2@tyrios.test` | Rep | their 15 leads |
| `manager@tyrios.test` | Manager | all 30 leads |

## Repository layout

This is a Melos monorepo using Dart pub workspaces. The root `pubspec.yaml` lists the workspace members and holds the Melos scripts. Every member has `resolution: workspace` in its own `pubspec.yaml`, and local packages depend on each other by name only (no `path:` entries).

```
tyrios/
├── pubspec.yaml            # workspace + melos scripts (lint, unit)
├── apps/
│   └── field_sales/        # the Flutter app: flavours, wiring, navigation
└── packages/
    ├── core_common/        # Failure types, UserRole, JWT decoding, token and connectivity contracts
    ├── core_network/       # Dio client, auth interceptor, failure mapping, connectivity monitor
    ├── core_storage/       # secure token store, Hive setup (LocalDb)
    ├── feature_auth/       # login feature: domain, data, Cubit, login page
    ├── feature_leads/      # leads feature: domain, data, offline queue, sync, Bloc, list and form
    └── mock_api/           # in-memory mock server exposed as a Dio HttpClientAdapter
```

### Dependency rules

```mermaid
graph TD
  app[apps/field_sales] --> feature_auth
  app --> feature_leads
  app --> core_network
  app --> core_storage
  app --> mock_api
  feature_auth --> core_network
  feature_auth --> core_common
  feature_leads --> core_network
  feature_leads --> core_common
  core_network --> core_common
  core_storage --> core_common
```

- Feature packages never depend on each other. Anything both need (roles, failures, the token contract) lives in `core_common`. The app passes data between features, for example the logged-in `UserSession` is handed to the lead screens through constructors.
- `core_common` depends on no other internal package.
- `mock_api` is only used by the app and, as a dev dependency, by `core_network` tests.

## Architecture

Each feature follows clean architecture with three layers:

```
presentation  →  domain  ←  data
(Bloc/Cubit,     (entities,    (repository impl, remote and local
 widgets)         policies,     data sources, DTO mapping,
                  validators,   queue, sync)
                  repository
                  interfaces)
```

- **Domain** is pure Dart: entities (`Lead`), validators, the permission policy and repository interfaces. It does not import Flutter, Dio or Hive.
- **Data** implements the interfaces. Repositories return `Either<Failure, T>` (fpdart), so expected outcomes such as offline, 403 and 409 are values the caller must handle, not exceptions that cross layers.
- **Presentation** holds no business logic. Widgets render state and send events. Validation rules, the status options a role may pick, and permission checks are in the domain and cubits.

### Bloc or Cubit

| Screen | Choice | Reason |
|--------|--------|--------|
| Login and session (`AuthCubit`) | Cubit | Call a method, get a state. No event stream to transform. |
| Lead form (`LeadFormCubit`) | Cubit | One action (submit), same reasoning. |
| Lead list (`LeadListBloc`) | Bloc | Needs event transformers: search is debounced and restartable (a new query cancels the old one), and "next page" is droppable so scrolling cannot fire overlapping loads. |

### Typed failures

`core_network` maps every `DioException` to a sealed `Failure`: `NetworkFailure`, `UnauthorizedFailure`, `ForbiddenFailure`, `ConflictFailure`, `ValidationFailure`, `NotFoundFailure`, `ServerFailure`, `UnknownFailure`. The UI shows `failure.message` and never raw server text.

## Auth and token refresh

- Login posts to `/auth/token`. The role is read from the JWT `role` claim before anything is persisted. A token with a missing or unknown role is rejected.
- Tokens are stored with `flutter_secure_storage` behind the `TokenStore` interface.
- On start the app restores the session by decoding the stored access token. This needs no network call, so starting offline works. If the access token is stale, the first request refreshes it.
- Access tokens in the mock expire after 60 seconds.

### Single-flight refresh

`AuthInterceptor` extends `Interceptor` and uses an `isRefreshing` flag and a `failedRequests` list:

1. A request fails with 401. If `isRefreshing` is already true, the request is added to `failedRequests` and waits.
2. Otherwise the interceptor sets `isRefreshing = true` (before any `await`) and calls `/auth/refresh` through a second Dio instance that has no auth interceptor.
3. When the refresh succeeds, new tokens are saved and every request in `failedRequests` is retried with the new access token.
4. If the refresh token is rejected (400, 401 or 403), tokens are cleared, every waiting request fails, and a session-expired event logs the user out. Network errors and 5xx during refresh do not log the user out.
5. A `finally` block always clears the list and resets the flag, so a failed refresh cannot leave the interceptor stuck.

Guards: `/auth/*` calls are never refreshed, a request is retried at most once, and a request whose 401 arrives after another refresh already finished compares its sent token with the stored one and simply retries.

A test fires five parallel requests with an expired token and asserts exactly one call to `/auth/refresh`.

## Offline and sync

### Reads

`LeadRepository.getLeads` is network-first. On success the page is saved to Hive. On a network failure or 5xx, and only then, it serves the cached leads (same ordering, search and pagination as the server) and marks the page `fromCache` so the UI shows a banner. Auth and permission errors are never hidden behind cached data.

### Writes: an outbox

Every create or edit goes through the same path, online or offline:

1. The permission check runs (see [Role-based access](#role-based-access)).
2. The lead is written to the Hive cache, so the UI updates immediately.
3. A `PendingOp` is appended to a persistent queue (a Hive box) and a sync is triggered.

The queue survives an app restart. Logout clears it together with the cache.

### Sync engine

`LeadSyncService` runs one drain at a time. A call made during a run asks for one more pass, so no trigger is lost.

- Operations are sent strictly in order. A transient failure (network, 5xx, session) stops the run and keeps the queue intact, so the same operation is retried on the next trigger.
- Permanent failures (422, 403, 404) cannot succeed on retry. The operation and any later edits to that lead are dropped, an unsynced create is removed from the cache, and a `SyncRejected` event tells the user.
- After a successful PATCH, the server version number changes. The remaining queued edits for that lead are rebased to the new version, otherwise the second edit would hit a false 409.
- A refresh from the server never overwrites a lead that still has unsynced local changes, and unsynced creates are shown at the top of the list.

### Triggers

`SyncTrigger` runs a sync at app start and every time connectivity returns (`connectivity_plus`). Writes and first-page loads also trigger one.

### No duplicate leads

The lead id is a UUID generated on the client when the form opens, not when it is submitted. `POST /leads` is idempotent: the same id returns the existing lead. If a request reaches the server but the response is lost, the retry sends the same id and the server returns the lead it already stored. The mock deliberately simulates this, and a test covers it.

## Conflict strategy (409)

**Server wins.** `PATCH /leads/{id}` carries the lead's `version`. If it is stale the server answers 409 with the current lead. The client then:

1. replaces its local copy with the server's version,
2. drops all queued edits for that lead,
3. shows a snackbar: the lead was updated elsewhere and the latest server version was kept.

Why this rule: it is simple, deterministic and safe. A rep never silently overwrites a teammate's or manager's change, and the app never loops on retries. The trade-off is that the rep's rejected edit is lost, so they must re-apply it. Merging fields or a conflict-resolution screen would be the next step but was left out of scope.

## Role-based access

- The role comes from the JWT `role` claim (`rep` or `manager`), read by `JwtDecoder` in `core_common`.
- `LeadPermissionPolicy` is the single rule: a rep cannot change a lead's status to Won or Lost. A rep can still edit other fields of a lead that is already Won, because the status is not changing.
- **Enforcement is in the data layer.** `LeadRepositoryImpl` runs the policy before any create or update is cached, queued or sent, so a forgotten UI check cannot bypass it. The mock server independently returns 403 as well.
- The form's status dropdown hides Won and Lost for reps as a usability layer on top.
- The client decodes the JWT but does not verify its signature. That is the server's job. The client only uses the role to shape the UI.

## Mock API

There is no backend. `mock_api` is an in-memory server exposed as a Dio `HttpClientAdapter`. Because it sits at the very bottom of Dio's stack, the real interceptors (auth header, 401 refresh, error mapping) run exactly as they would against a real server, and switching to a real backend means removing one line.

| Method | Path | Notes |
|--------|------|-------|
| POST | `/auth/token` | `{email, password}` returns `{accessToken, refreshToken}` |
| POST | `/auth/refresh` | `{refreshToken}` returns new tokens. Refresh tokens are single use. |
| GET | `/leads?page=&q=` | Reps get their own leads, managers get all. 20 per page. `q` filters by name. |
| POST | `/leads` | Client sends the id (UUID). The same id returns the existing lead. |
| PATCH | `/leads/{id}` | Body includes `version`. Stale version returns 409 with the current lead. |

Seed data is 30 leads across `rep1` and `rep2`. Behaviour required by the brief:

- Access tokens expire after 60 seconds.
- About 10% of requests fail with a 500.

Extra behaviour used to exercise the client:

- Half of the failed `POST`s are applied on the server before the 500 is returned (a "lost response"), to prove retries do not duplicate.
- Refresh tokens are single use, which exposes any double-refresh bug.
- Latency of 150 to 500 ms so loading states are visible.

Mock tokens are stateless, so a stored session still works after the app (and therefore the mock) restarts.

## Flavours

| | dev | prod |
|---|---|---|
| App name | TYRIOS Dev | TYRIOS Sales |
| Android application id | `com.tyrios.field_sales.dev` | `com.tyrios.field_sales` |
| Base URL | `https://dev-api.tyrios.test` | `https://api.tyrios.test` |
| Dev tools (simulate-offline switch) | shown | hidden |
| Entry point | `lib/main_dev.dart` | `lib/main_prod.dart` |

Both entry points call a shared `bootstrap(AppConfig)`, and no URL or app name is hard-coded elsewhere. Both flavours can be installed on one device at the same time. Both talk to the in-app mock, which ignores the host, so the base URLs differ only as configuration.

Android flavours are configured with `productFlavors` in `android/app/build.gradle.kts`. iOS flavours are not configured.

### Simulating offline in dev

Because the mock lives inside the app, turning off the real network does not break its calls on its own. `DevNetwork` combines the real connectivity (`connectivity_plus`) with a manual switch (the wifi icon in the dev app bar) and makes the mock fail like a dead network when either says offline. The switch is reset on logout. In prod, real airplane mode drives the offline banner and the sync trigger the same way.

## Testing

```bash
melos run unit
```

Coverage highlights:

- `core_common`: role claim mapping, JWT decoding.
- `mock_api`: login, role visibility, pagination, token expiry, refresh single-use, idempotent create, 409, role 403, search.
- `core_network`: five parallel 401s cause exactly one refresh, a rejected refresh logs the user out, error mapping.
- `feature_leads`: validators, permission policy, repository (online, offline fallback, no fallback on 401, role enforcement), queue and sync (offline create then sync, lost-response retry does not duplicate, 409 server wins), list Bloc (loading, failure, pagination without duplicates), form Cubit, sync trigger.
- `feature_auth`: auth Cubit, validators.

## Assumptions and deviations

- **Hive:** the community fork `hive_ce` is used instead of the original `hive` package. The API is the same and the fork is maintained.
- **Random 500s skip `/auth/*`** by default, so login and token refresh stay reliable during demos. `MockApiConfig.failAuthEndpoints` turns this on. The refresh logic already treats 5xx during refresh as transient.
- **Packages beyond the minimum:** `core_common`, `feature_auth` and `mock_api` were added next to `core_network`, `core_storage` and `feature_leads`.
- **Libraries:** `fpdart` for `Either`, `equatable`, `bloc_concurrency` and `stream_transform` for the list Bloc transformers, `uuid` for ids, `connectivity_plus` for network state.
- **Melos scripts** are named `lint` and `unit` (Melos 8 also ships built-in `analyze` and `test` commands).

## Known limitations

- **Lost PATCH response:** if a PATCH is applied on the server but its response is lost, the retry hits a 409 against its own earlier success. The final data is correct, but the user sees the conflict message.
- **No retry timer:** failed syncs retry on the next trigger (app start, reconnect, a write, or a list load), not on a backoff schedule.
- **Connectivity vs. internet:** `connectivity_plus` reports whether a network interface is up, not whether the internet works. A phone on Wi-Fi without internet looks online. Requests then fail, the repository serves the cache, and the queue keeps its items until the next trigger.
- **Conflict visibility:** after a 409 the cache already holds the server's version, but the list shows it on the next refresh.
- **Search** matches lead names only, as the brief specifies.
- **iOS flavours** are not set up.