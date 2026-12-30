---
name: linkedin-quote-card
description: Generate an Alta Beacon LinkedIn quote card in Canva by cloning Chad Dalton's "LinkedIn Quote Card" template, replacing the quote text, exporting a lossless PNG at 1200×1500, and saving it into the Chad-LinkedIn-Content workspace's `quote-cards/` folder with a filename that ties back to the Post_Library. Use whenever the user wants a quote card, pull-quote graphic, or shareable image for a LinkedIn post — phrases like "make a quote card", "build the card for this post", "quote graphic in Canva", "download the card". Requires Canva MCP tools (mcp__claude_ai_Canva__*).
---

# LinkedIn Quote Card — Canva template automation

Turns a one-line quote into a downloadable PNG using Chad's existing branded template. The template already has his avatar, name (`Chad Dalton`), and handle (`@dynamicschad`) locked in — only the quote text changes per post.

## Inputs
- **Quote text** — the single line that goes on the card. Ask the user if not provided. Use the post's **takeaway, not its opening line**: the hook already sits right above the image, so repeating it adds nothing. The line should make sense to someone who sees only the card. Keep it short enough to fit two lines at the template's font size (~65-75 characters is the sweet spot; the box will wrap up to ~3 lines but 4+ looks cramped).
- **Export format** (optional) — defaults to PNG, 1200×1500, lossless, opaque background. Only deviate if the user asks.

## Steps

**Tools.** These are the Canva connector's tools as of 2026-12-30 (`start-editing-transaction`, `perform-editing-operations` and `commit-editing-transaction` are gone). If only an `authenticate` tool shows up, run it and have Chad sign in to Canva first.

1. **Find the template.**
   Call `mcp__claude_ai_Canva__search-designs` with `query: "LinkedIn Quote Card"`, `sort_by: relevance`.
   Take the top result whose title is exactly `LinkedIn Quote Card`.
   The known ID is `DAGx0xobY0Q` — if the search returns that ID, skip straight to step 2. If it doesn't come back (template renamed / deleted / new account), stop and tell the user.

2. **Copy the template** so edits don't touch the source.
   `mcp__claude_ai_Canva__copy-design` with the template's design ID. Grab the new design's ID and `edit_url` from the response.

3. **Open the copy for editing.**
   `mcp__claude_ai_Canva__read-design` with the copied design ID, `open_transaction: true`, and `filter: { "fields": ["design_content", "thumbnails"] }`.
   Save the `transaction_id`. The response also returns Canva's current `code_guide`; if it disagrees with the steps below, follow the guide.

4. **Identify the quote text element.** The response lists three text elements. Pick the one whose `textRegions[0].characters` is **neither** `Chad Dalton` **nor** starts with `@` — that's the quote body. Use its `locator_id`. Do not hardcode element IDs; they can drift.

5. **Replace the quote text.**
   `mcp__claude_ai_Canva__edit-design-v2` with the `transaction_id`, `page_index: 1`, `finalize: "keep_open"` and this `code`:
   ```js
   const ops = [];
   ops.push(replace_text({ locator_id: "<quote locator_id>", text: "<line one>\n<line two>" }));
   return ops;
   ```
   Use `\n` to break the line where it reads best. If a quote contains double quotes or backslashes, escape them.

6. **Check the response.** Confirm the quote text is right and there are no `layout_warnings`. A thumbnail may not be available (`thumbnails_unavailable`); that is normal, and step 10 covers the visual check. If the quote runs past 3 lines (box height over about 201), tighten the wording rather than resizing the box.

7. **Commit.** Call `mcp__claude_ai_Canva__edit-design-v2` again with the same `transaction_id`, `finalize: "commit"` and no `code`. Edits are lost without this step.

8. **Export.**
   `mcp__claude_ai_Canva__export-design` with the copied design ID and `format`:
   ```json
   { "type": "png", "width": 1200, "height": 1500, "lossless": true }
   ```
   Do not set `transparent_background` unless the user asks — the template has a navy background and needs it opaque.

9. **Download to the workspace.** Save the PNG into the `quote-cards/` folder of the `Chad-LinkedIn-Content` repo (usually checked out next to the current repo; if it isn't there, ask where to save it; create the folder if it doesn't exist) using `curl -s -o <path> "<export url>"`. Filename convention:

    ```
    YYYY-MM-DD-<short-slug>.png
    ```

    - `YYYY-MM-DD` = the post's publish date if known, otherwise today.
    - `<short-slug>` = 3-5 kebab-case words pulled from the quote, distinctive enough to match the Post_Library entry (e.g. `security-last-tested-first-needed`, `azure-subscription-cleanup-orphans`).

    This mirrors how `Post_Library.md` indexes posts by `MM/DD/YY — Topic [Tier]` — same date-first ordering, so scanning the folder lines up with scanning the Library.

10. **Look at the exported image.** Open the downloaded PNG and check the wording, the line breaks and that nothing is cut off before showing it to the user. To change the quote later, edit the same copy from step 3 and replace the old PNG, so only one card exists per post.

11. **Return** the local file path (as a clickable relative link so it opens in VS Code), the Canva `edit_url` from step 2, and the raw download URL as a backup. Note the raw URL is a short-lived signed S3 link (~12 hours); the local copy is the durable artifact.

## Notes
- Do **not** edit the original template design (`DAGx0xobY0Q`). Always work on a copy.
- The template is a fixed-page (non-responsive) design, so `replace_text`, `find_and_replace_text`, `format_text`, `update_fill`, `resize`, and `move` are all allowed if the user asks for a variant.
- Name/handle live in separate text elements. If the user ever asks to change author attribution, target those two elements the same way.
- If the post gets published on a different date than the draft date used in the filename, rename the file at publish time so it still lines up with the Post_Library section header.
