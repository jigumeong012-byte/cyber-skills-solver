# Publishing to Notion

## Location

Add a **new row** to the competition database and write the solution in that row's body.

Find the database without asking when possible (no config file, so plugin updates never wipe a setting):

1. Search Notion for databases named like `기능경기대회`, `Skills Competition`, `skills competition`, `기능대회`.
2. Exactly one match → use it. Several → ask once which one. None → offer to create `Skills Competition` under a page the user names, or reply in chat instead.
3. Fetch the data source before writing to get the title property name.

Row title: **the problem number the user gives, exactly as given** (e.g. the user says `26_전국_000007` → title `26_전국_000007`). No date.
If the user did not give a problem number, ask for it in one line before writing. Do not guess it from the task sheet.

- If the same title exists, create a new row with ` v2`, ` v3` appended.
- **Never write into existing rows or their child pages**, even when a row looks like the same task.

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
