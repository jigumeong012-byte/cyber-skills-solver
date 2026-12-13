# Publishing to Notion

After the solution passes the Step 7 review, publish it to Notion if a Notion connector is available. Always deliver the files too.

## Target location

```
<parent page>                     e.g. Security
└─ <competition database>         e.g. Skills Competition (title property, any name)
   └─ <task number> (row)         e.g. 26_National Task 1
      └─ <solution page>          e.g. Solution v1 (2026-12-13)
```

Find the database in this order:

1. **Configured default** (below). If set, fetch it and use it.
2. If not set, search Notion for a database whose name mentions skills competition / 기능경기대회 / tasks, show the user what you found, and ask which one to use. Suggest they fill in the default below so they are not asked again.
3. If the user has none, offer to create a database `Skills Competition` (one title property `Name`) under a page they choose, or skip Notion.

### Configured default

Edit these two lines after installing to point at your own database:

```
DATABASE_NAME: (not set)
DATA_SOURCE:   (not set — e.g. collection://xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)
```

Always fetch the data source before writing to learn the exact title property name.

## Row title (task number)

- Follow the format of existing rows in the database (e.g. `24_Regional Task 3`). If the database is empty, use `<YY>_<competition> Task <n>`.
- Read year, competition and task number from the task sheet cover. Ask if unknown.
- If a row with that title exists, reuse it. Never create a duplicate.

## Solution page

- Create `Solution v<n> (<YYYY-MM-DD>)` with the row page as parent. If a solution already exists, increment n. Never overwrite.
- For "update the existing solution", fetch that page and change only what is needed.
- If the content is too large for one call, create the page with the top part, then append each area toggle with `insert_content` (position end).

## Page structure

Only the summary is visible; everything else is a collapsed toggle.

```
<quote>
Based on: task sheet <version> / marking sheet <version>
Run order: `apply.sh` → `verify.sh`
[CONFLICT] / [CHECK]: <or "none">
</quote>

<toggle heading="h2">
Parameters
  (table)
</toggle>

<toggle heading="h2">
Requirement matrix
  (table)
</toggle>

<toggle heading="h2">
<area — e.g. Cilium install, DNS, Nginx>
  <toggle>                          ← only when there are several hosts (e.g. FW, NS2)
  <host>
    <toggle heading="h3">
    <mark ID> <action>
      Why: one or two sentences
      (code block — how)
      Check: (code block + one-line expected output)
      <toggle>
      If it fails
        <toggle>
        <symptom string — e.g. Active: failed>
          cause in one line
          (code block — diagnostic and fix commands)
        </toggle>
      </toggle>
    </toggle>
  </toggle>
</toggle>

<toggle heading="h2">
Persistence check
</toggle>

<toggle heading="h2">
Self-grading (verify.sh)
</toggle>

<toggle heading="h2">
Apply script (apply.sh / device blocks)
</toggle>
```

## Keep it short

- No emojis or decorative symbols. States are text: `[CONFLICT]`, `[CHECK]`, PASS/FAIL.
- No callouts (Notion adds a default icon). Use `<quote>` for the summary.
- Step title: `<mark ID> <action>` on one line, e.g. `1-2 Create namespace web`.
- "Why" in two sentences or fewer; three only for a first-time concept.
- Do not repeat what a code block says. Bold at most once per step.

## Notion Markdown notes (tested)

- Toggles: `<toggle>` / `<toggle heading="h2|h3">`. The first line is the title; children start after a blank line. No blank line right next to the opening or closing tag.
- Always fenced code blocks. If the code contains ``` use a four-backtick outer fence.
- Wrap file names, commands and values in backticks. Bare `apply.sh` is turned into a link to `http://apply.sh`.
- HTML tags such as `<div>` or `<details>` are saved as literal text. Put text like `<ID>` in backticks or escape it as `\<`.
- Use pipe tables; escape `|` inside cells as `\|`.

## After publishing

- Fetch the page and confirm the toggle structure (no code block escaped its toggle).
- Give the page link in the reply.
