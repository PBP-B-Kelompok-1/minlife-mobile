# Posts
Author: Jovan Finesta - 2506599144

## Code Structure
Follows the [Flutter app architecture guide](https://docs.flutter.dev/app-architecture/guide) with the MVVM (Models, Views, View-models) schema

## Features
This Flutter project encompasses roughly the same features as the web version.

### Main Features
- Posts CRUD: frontpage feed, per-post page, create/edit/delete post
- Post and comments upvotes and downvotes
- Post tags
- Threaded comments and replies
- Comment upvotes and downvotes
- Soft-deleted comments
- Elevated moderator permissions on user posts & comments

### Extra Features
- AJAX-based dynamic fetching on posts and comments; particularly comments
- Simple loading and empty states
- Daily minimalist quote (via [custom API](https://github.com/PBP-B-Kelompok-1/minimalist-quotes-api))
- Authentication redirection
- Rich-text post and comment editor with `flutter_quill`
  - which is translated into HTML (the form which the backend accepts) via `vsc_quill_delta_to_html`
- Post content display
  - from HTML to Flutter widgets using `flutter_html`
- User avatar fallback and user profile linking
- Action menus

### Module Integrations
- Links to user profile
- Announcement preview on frontpage
- Weekly Challenge submissions through the regular Post form
- A `Weekly Challenge` tag that identifies submissions
- A `challenge_image` proof upload is required for tagged challenge Posts

## AI Usage
AI chatbots and agents were *absolutely* used in the making of this project for complex and exhaustive work (tools: codex and copilot), but changes are reviewed manually before they are accepted.

#### Chatbot/Agent logs
- Base themes as per the django app: https://www.perplexity.ai/session/945d4d6e-c69f-428f-acf8-88c2d4bfd734
- Project structure: https://claude.ai/share/150d4d5d-bc26-4425-82ce-67c484ef87e5
- BaseAppBar: https://chatgpt.com/s/cx_6b00477f01648191887e9f8c32045900
- UI for frontpage, post details page, form: https://chatgpt.com/s/cx_6b13db13b80c8191bfbc34bda6e04037
- API with best practices: https://chatgpt.com/s/cx_6b13ecf5926081918e4e84a1bdaca2a9
- Fetch Posts and Comments from API: https://chatgpt.com/s/cx_6b1694e09490819191d7317a44783af5
- Frontpage posts client-side paging: https://chatgpt.com/s/cx_6b16a71cde3c819186d107e1c0df1b00
- Image uploads: https://chatgpt.com/s/cx_6b1905e2f8008191868892c69c06abda
- Undid flutter quill image uploads: https://chatgpt.com/s/cx_6b190a6399108191b5b853cad5d46971

> There are a lot of AI logs I couldn't include because VSCode's Copilot extension does not support chat history sharing
