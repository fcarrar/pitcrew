# Contributing to pitcrew

Thanks for taking a look. pitcrew is a small set of Claude Code skills, templates, docs and two
shell scripts. Contributions that keep it **generic, short and safe by default** are welcome.

## What's in the box

- `skills/<name>/SKILL.md`: one role each. The frontmatter (`name`, `description`) is what Claude
  Code reads to decide when to use the skill; the body is its instructions.
- `templates/`: files people copy and fill in (rules, briefs, status file, update, crons, goal spec).
- `docs/`: how the pieces fit, with Mermaid diagrams.
- `bin/`: `heavy-run`, `pr-gate` and the installer. `tests/test_heavy_run.sh` is the only test
  suite: run it after any change to `heavy-run`.

## Ground rules

1. **Stay generic.** No real company, product, customer, person, ticket id, hostname, path under a
   home directory, or secret. Use the placeholders: `example-api`, `EX-101`, `your-org`,
   `you@example.com`. A quick check before you push:

   ```bash
   grep -rnE '/Users/|/home/[a-z]|@[a-z0-9-]+\.(com|io|dev)' --exclude-dir=.git . | grep -v example
   ```

2. **Keep a lesson, drop the war story.** Encode hard-won rules as the rule plus the reason ("apply a
   migration right before its deploy, because older pods can't boot once it runs"), never as a dated
   incident tied to a private system.

3. **No real screenshots.** Diagrams are Mermaid or hand-written SVG; example output is invented and
   labelled as illustrative. A screenshot of a real session, dashboard, tracker or repo leaks data.

4. **Safety gates are not optional.** Dev before production, red never ships, launches and
   destructive changes go to a human. New autonomy is opt-in and downgrades safely.

5. **Every line is read on every turn.** Rules and skill descriptions sit in the model's context.
   Cut what the model already does by default; prefer one sharp word to a sentence.

## Pull requests

- One concern per PR.
- Describe the behaviour change and how you tried it.
- Put `Review depth: light` in the body when the change can't break behaviour (prose, docs).

By contributing you agree your work is licensed under the repo's [MIT License](LICENSE).
