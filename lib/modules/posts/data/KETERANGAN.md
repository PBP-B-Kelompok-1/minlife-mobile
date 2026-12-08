Services dan repository masuk ke sini. Services buat konek ke API website,
repository yang manggil services dan proses data (dijadikan class yg tersedia di
folder `models`).

Current flow:

`PostsRepository` → `PostsApiService` → shared `ApiClient` → Django API.

Use `PostsRepository(PostsApiService(apiClient), apiClient).getPosts()` from a
state layer. The default host is the deployed PWS host; override it per build
with `--dart-define=API_BASE_URL=https://your-host`.

The deployed JSON API supports post creation at `/api/v1/posts/create`, post
updates at `/api/v1/posts/{id}/update`, and comment/reply creation at
`/api/v1/posts/{id}/comments/create`. Mutations require the Django session
cookie; the shared `ApiClient` uses the headers maintained by `CookieRequest`
after login.

The tag catalog is available at `/api/v1/tags/` and is loaded through
`PostsRepository.getTags()`. Weekly Challenge posts require an image, but image
upload is not implemented in the mobile form yet.
