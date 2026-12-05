Services dan repository masuk ke sini. Services buat konek ke API website,
repository yang manggil services dan proses data (dijadikan class yg tersedia di
folder `models`).

Current flow:

`PostsRepository` → `PostsApiService` → shared `ApiClient` → Django API.

Use `PostsRepository(PostsApiService(apiClient), apiClient).getPosts()` from a
state layer. The default host is the deployed PWS host; override it per build
with `--dart-define=API_BASE_URL=https://your-host`.

`ApiClient` supports JSON GET, POST, PUT, PATCH, and DELETE. The deployed
posts JSON API currently exposes list, vote, and delete endpoints; creation
and editing are Django session/CSRF HTML forms, so they need a documented JSON
endpoint (and authentication flow) before being added to this repository.
