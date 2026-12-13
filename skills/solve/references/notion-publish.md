# Publishing to Notion

## Location

```
<competition database> → <task number row> → "Solution v<n> (<YYYY-MM-DD>)" child page
```

Find the database without asking when possible (no config file, so plugin updates never wipe a setting):

1. Search Notion for databases named like `기능경기대회`, `Skills Competition`, `skills competition`, `기능대회`.
2. Exactly one match → use it. Several → ask once which one. None → offer to create `Skills Competition` under a page the user names, or reply in chat instead.
3. Fetch the data source before writing to get the title property name.

- Row title: follow existing rows (e.g. `24_Regional Task 3`); otherwise `<YY>_<competition> Task <n>`. Read it from the task sheet cover; ask if unknown.
- Reuse an existing row with the same title. If a solution already exists, increment v (never overwrite).

## Page format

Only the summary is visible; everything else is a collapsed toggle.

````
<quote>
[CONFLICT] ... / [CHECK] ...   (omit the block if none)
</quote>

<toggle heading="h2">
<host or device — e.g. FW, NS2, master>

<toggle heading="h3">
<mark ID> <action>

Why in one sentence.

```bash
(commands)
```

Check: `check command` → expected result

<toggle>
If it fails

- `symptom string` → `fix command`
</toggle>
</toggle>
</toggle>
````

## Notes

- The first line of a toggle is its title; content starts after a blank line. No blank line right next to a tag.
- Use fenced code blocks. If the code contains ``` use a four-backtick outer fence.
- Put file names and commands in backticks (bare `apply.sh` becomes a link). No HTML tags such as `<div>`.
- If the page is too large for one call, add host toggles one at a time with `insert_content` (position end).
