---
name: uatu
description: "Reports how the harness is actually used, what changed upstream in Claude Code, and whether policy still matches research/*.md, as research-note refreshes plus at most seven proposed changes, each with its evidence and the exact edit; an edit lands only after the human approves it, here or by merging its pull request. Use for the weekly harness report, `/uatu <skill-dir>` to check one skill's craft, or `/uatu setup` to check the install."
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/uatu-digest.sh *), Bash(${CLAUDE_SKILL_DIR}/scripts/uatu-setup.sh *), Bash(git log *), Bash(find *), Bash(git fetch *), Bash(git worktree add *), Bash(git worktree remove *), Bash(git add *), Bash(git commit *), Bash(git push -u origin uatu/*), Bash(gh label list *), Bash(gh pr create *), Bash(gh pr list *), Bash(glab label list *), Bash(glab mr create *), Bash(glab mr list *), Bash(glab mr view *), Bash(gh pr view *), Bash(mkdir -p ~/.cache/uatu/research), Bash(cp ~/.cache/uatu/research/*), Bash(rm ~/.cache/uatu/research/*), Bash(diff -u research/*)
---

The observer. It reads upstream Claude Code changes, how the harness is really used, and
policy against the research, and comes back with recommendations the human can veto.

Every `uatu/`, `research/` and policy path below is relative to the **UATU home**: `$UATU_HOME`
if set, else `~/.claude`. The digest creates `uatu/declined.md`, `uatu/sources.md` and
`research/` there when absent. Terms: [GLOSSARY.md](GLOSSARY.md).
`UATU_LESSONS` and `UATU_PAPERCUTS` name two optional logs; unset, the digest says so and
that channel is skipped.

The digest's **Mode** line names this run's mode:

- **PR mode** — the home is a git repo whose `origin` is on GitHub or GitLab, its CLI (`gh` or
  `glab`) is signed in, and a `uatu` label exists. Each edit to a file the home repo tracks
  becomes a pull request labelled `uatu` — a merge request on GitLab. Work in the home on
  branch main. Every `gh` command below has its `glab` line next to it; use the one that
  matches the origin.
- **Local mode** — anything else. After the report the human answers each recommendation here
  ([7](#7-ask-local-mode)). Nothing is committed in local mode, not even the report.

`UATU_MODE=local|pr` overrides the pick. A `gh` or `glab` call that exits non-zero in a PR-mode run drops
the rest of the run to local mode. Never create the label.

Three rules decide everything below:

- **Deterministic first, judgment second.** Counts come from the digest script, not from you.
  A recommendation with no number or `file:line` behind it does not ship.
- **Apply an edit only after the human approves it in this run.** In local mode that is an
  Apply answer; in PR mode the edit lands on a `uatu/*` branch in a throwaway worktree and the
  merge is the approval — uatu never merges. Its own `uatu/` files need no approval.
- **Edits stay inside the home**, files reached through its symlinks included. A diff into
  any other repo stays in the report.

Scope is **the harness**: every repo `~/.claude` links into, the runtime it runs on, and
upstream. A repo's own product work stays out.

The report, and every pull request title, body and commit message, goes to a public repo: it
names repos, skills and counts, and never quotes prompt text or paths and plugin keys from repos
outside the ones `~/.claude` links into.

`/uatu <skill-dir>` runs only the skill-craft check in [Policy](#policy) on that one skill,
inline, and prints its block. No digest, no report, no commit.

`/uatu setup` runs `${CLAUDE_SKILL_DIR}/scripts/uatu-setup.sh` and prints its output. Lines
starting `offer <name>` are migrations from 0.1: ask once, multi-select, which to apply, run
`uatu-setup.sh --apply <names joined by commas>` with the chosen ones, print that output, and
stop. With no `offer` line, or nothing chosen, just stop. A `note` line is the human's to act on.

## 1. Digest

```sh
${CLAUDE_SKILL_DIR}/scripts/uatu-digest.sh
```

Writes `~/.cache/uatu/digest.md` and appends one row to `uatu/history.tsv`. Without git the
digest skips the git-based signals and says so.
The cache sits outside the checkout so a run from a worktree still has last week's doc baselines.
Costs no tokens. Read the digest file; do not re-derive its numbers by hand.
Start it with `run_in_background` and wait for its completion notice: it can take over ten minutes,
and a foreground call is stopped at ten.

If a section reads `fetch failed`, say so in the report and draw no upstream conclusion from
that page this run.

## 2. Read what already happened

- Declines — every recommendation the human rejected, with the reason: `uatu/declined.md`,
  and in PR mode also closed, unmerged pull requests labelled `uatu` (the last comment is the
  reason). **Never propose one of these again.** If new evidence genuinely overturns a
  decline, say which line it overturns and what changed; otherwise stay silent.
  ```sh
  gh pr list --state closed --label uatu --limit 1000 --json title,body,comments,mergedAt
  ```
  Keep the entries whose `mergedAt` is null. On GitLab, `--closed` already leaves merged ones
  out; read each one's comments for the reason:
  ```sh
  glab mr list --closed --label uatu --per-page 100 -F json
  glab mr view <iid> --comments
  ```
  A closed pull request titled `refresh research/<f>` is never a decline.
- The last two reports in `uatu/`, and in PR mode open `uatu` pull requests
  (`gh pr list --label uatu` or `glab mr list --label uatu`) — an open recommendation is a follow-up line, not a fresh
  recommendation. A deferred one may come back as a fresh recommendation. A **Held back** line
  in those reports is not a decline: that suggestion returns only with new evidence or a
  different fix.
- `research/*.md` — the guidance every judgment is measured against. Their staleness is
  step 3's.
- `uatu/history.tsv` — three rows or more make a trend; fewer make a number. Rows before
  schema 4 count one product's setup, not every linked repo. In rows before schema 5,
  `changelog_new` counts releases above the installed CLI, not above the last run's.
  `cli` is the last CLI whose releases were listed, so a run that could not read the changelog
  repeats the previous value.
- `uatu/sources.md` — which sections of a dropped issue count as tips, and why the
  source is trusted. Read nothing from an issue that this file does not name; a source
  with no `section:` line is read whole.

Any `gh` or `glab` call in this step that exits non-zero — wrong account, no access, no network — is a
failure, not an empty result: the run is in local mode from here, and the command and the
first line of its stderr go in **Not looked at**. "No declines" and "no open pull requests"
apply only when the call succeeded. When the declines call failed, say the recommendations
are unchecked against pull-request declines.

Convert every inbox file the digest marks **to convert** before judging: a `.pdf` with Read, a
`.url` (one URL per file) with WebFetch, each into the `.md` the digest names. Then judge it as
**new**.

## 3. Refresh research notes

A note whose sources moved is redrafted before anything is judged against it. The draft of
`research/<f>.md` is `~/.cache/uatu/research/<f>.md`; beside it, `<f>.state` holds up to two lines:

```
checked: <version> <date>
pr: <url>
```

First settle what the human already answered. A `pr:` whose pull request is merged or closed
deletes the draft and the `pr:` line and keeps `checked:`, so the note does not fire again at
once; one still open skips the note this run.

```sh
gh pr view <url> --json state
glab mr view <url> -F json
```

A note newer than its draft (`find research/<f>.md -newer ~/.cache/uatu/research/<f>.md`
prints it) was refreshed by hand: delete the draft.

Then a note is refreshed when any of these holds:

- the digest has a `Cited by: research/<f>.md` line;
- the digest's `Newest release` is above the later of the version in the note's first three
  lines (its draft's, when one exists) and `checked:`'s version — with neither, it holds;
- the later of that header's date and `checked:`'s date is more than four weeks old.

`mkdir -p ~/.cache/uatu/research`, then start one `opus` subagent at `effort: high` per refreshed note, in
parallel, from its draft when one exists. Brief it with the note, the trigger — the diff files
the `Cited by:` lines name, the changelog entries above the later of the note's version and `checked:`'s in
`~/.cache/uatu/CHANGELOG.md`, or, for age alone, the note's own cited pages to re-read — and
these rules:

- First decide whether the change touches a claim the note makes. If not, write no draft and
  leave an existing one as it is.
- Keep the H1 and the note's own date convention; update its checked-through line.
- Cite every claim inline.
- Keep the note's unverified section under its own heading.

Either way, write `checked: <Newest release> <today>` to the state file. No `Newest release` line (the changelog fetch failed) means skip this step and say so.

## 4. Judge

From here on, a research note means its draft when one exists. A finding that rests on a draft
cites `refresh <f>`, not `research/<f>.md:<line>`.

Coverage is **reported, not asserted**. The transcript store spans two dozen CLI
versions and two spellings of `sessionId`; a field missing from some records is a fact for
the report, not a failure. No threshold fires until three rows of history exist.

Eight channels, in this order:

**Behaviour.** Prompts typed three times or more → a skill candidate. A correction count
that jumps → name the prompts. A tool-error signature with a double-digit count → the fix is
usually one line in a skill or one allow rule, and the signature says which.

**Setup hygiene.** An authored skill with no invocation in the window — propose deleting it
or say why it is a keeper. The `### skill-doctor` block is the listing-cost verdict: a
never-invoked skill with listing context is a deletion candidate the same way. A skill that
lives under `~/.claude/plugins/` — installed from a marketplace, not linked into
`~/.claude/skills` from a repo you write — is removed by disabling its plugin, never by
deleting its files: a deleted copy comes back on the next update. The skill-doctor block's
synced-from-claude.ai summary line is report-only — a deleted copy re-downloads; the fix is
disabling it on claude.ai. uatu's own counts stay the source for authored skills.
`skill-doctor failed` means no verdict this run. A `verify.sh` reading **DRIFT** whose output
names a detached link is **urgent**: the CLI has replaced a symlinked file and live config has
silently stopped being tracked. The recovery is that repo's own installer — name it from the failing
`verify.sh` output, which says what to run. `~/.claude` reading **DRIFT** under `git status` is
a CLI save or a hand edit — commit or revert it (ADR 0015); not urgent. A `T` entry is
a detached link: urgent, as above.
Each line under `### Skill headers` is a skill that loads with its frontmatter silently
dropped: one recommendation per file, its fix the diff. A file under `### CLAUDE.md length`
past the limit a `research/*.md` note sets is a recommendation to trim it.
The first report in a calendar month adds one manual action, never run by uatu: run
`/doctor prompt-audit` in a session.

**Upstream.** Releases newer than the last run's CLI, and changed doc pages. A finding
that needs a newer version than the digest's `This session runs on` line says so. The bar is
narrow: does it change a finding in `research/*.md`? A new hook event, a new skill
frontmatter field, a scheduling feature that reaches `~/.claude`, a model ID a skill names
that no longer exists — take the IDs from the digest's "Model IDs named" list and check them
against the current IDs in the `claude-api` skill (load it with the Skill tool); never infer
current IDs from the changelog or docs. If `claude-api` does not load, say so and draw no
model-ID conclusion. "47 releases happened" is not a recommendation. A changed page with a
`Cited by:` line feeds step 3, never a recommendation.

**Retention.** `cleanupPeriodDays` and the oldest surviving transcript. The history file is
what makes the trend outlive the sweep; if a column has gone flat because data expired,
say that rather than reading it as a change in behaviour.

**Sources.** Every issue the digest marks **new** under *Sources*. A tip becomes a
recommendation only when it maps to one concrete edit in a linked repo — a `file:line` and a
diff; the tip itself is quoted as evidence with its `inbox/<issue>.md:<line>`. Rank tips by
corroboration: a tip that names a signature already in the Behaviour or Setup-hygiene
numbers outranks one that stands alone. A tip about a runtime feature is Upstream and meets
that bar, not this one. A source under `## Pointers` in `sources.md` is a lead to check, never
evidence. Everything else goes under **Noted** in the report, once; the issue is never
re-read, so a noted tip is never raised again.

**Lessons.** Each open entry the digest lists under *Logs* maps to one edit in the skill or
script it names — a `file:line` and a diff. Cite the entry as `<file>:<line>` and never quote
it. An entry that maps to no edit is not raised.

**Papercuts.** Read the log the digest names. A symptom logged twice or more, however
worded, or whose fix is a workaround, becomes a recommendation naming the tool, config or
skill to change. Cite entries by line and never quote them: they name repos outside the
linked ones.

**Policy.** See the next section. Its findings become recommendations like any other.

## Policy

The axis the drift checks cannot see: they check a machine, this checks policy
against the guidance in `research/*.md`.

Run the sweep only when `research/` or a policy file changed since the last report:

```sh
git log --oneline --since="<last report's date>" -- research <the targets listed below>
```

When the home is not a git repo, compare file times instead:

```sh
find research <the targets listed below> -newer uatu/<last report>.md
```

Neither command sees an authored skill: its files live in the repo its link points into. Run
the sweep too when this prints a file of one:

```sh
find -L skills -name '*.md' -newer uatu/<last report>.md -not -path 'skills/.*' -not -path 'skills/synced/*'
```

Run it too when a draft is newer than the last report:

```sh
find ~/.cache/uatu/research -name '*.md' -newer uatu/<last report>.md
```

With no earlier report, run the sweep. Empty output: the report's Policy section is one line,
`unchanged since <date>`. Otherwise run the sweep in one `fable` subagent at `effort: high` that reads every target below, so it can see where two
targets disagree (a rule in `CLAUDE.md` that the output style undoes). Findings come back with
`file:line`.

- `CLAUDE.md`
- `output-styles/*.md`
- `agents/*.md`
- `settings.json`
- `skills.txt`
- every authored skill (Skill-craft below)

Every finding cites `research/<file>.md:<line>`, or `refresh <file>` when it rests on a draft.
If no `research/` file bears on a topic, stay silent on it — do not reason from your own
knowledge of what Anthropic recommends.
**Skip claims the research file marks unverified** — anything under an "Unverified / could
not confirm" heading, or hedged inline. Do not report them, do not list them.

### Currency — a config artifact against guidance

Walk the `research/*.md` sections that bear on the artifact. Classify each bearing
recommendation:

- **contradiction** — the artifact does the opposite of the guidance. Reported first.
- **gap** — the guidance covers a topic the artifact is silent on.
- match, or deliberate divergence — not reported. `research/anthropic-best-practices.md`
  has a "Divergences worth noticing" section listing known deliberate calls; check it
  before reporting, and drop any finding that only restates one.

### Skill-craft — a skill authored here against Agent Skills guidance

Only for authored skills — live `~/.claude/skills` links into a git repo — or the
`/uatu <skill-dir>` target. Source:
`research/anthropic-best-practices.md` §3.

Mechanical — run these, do not just describe them:

- opening `---` is line 1, frontmatter parses
- `name`: ≤ 64 chars, lowercase / digits / hyphens only, no "anthropic" or "claude"
- `description`: non-empty, ≤ 1024 chars, states both what it does and when to use it
- `SKILL.md` body under 500 lines
- file references exactly one level deep from `SKILL.md`
- no exec bit on bundled files that are not scripts

Judgement:

- description is third person with concrete trigger terms
- body is standing instructions, not one-time steps — it is sticky across turns once loaded
- one default with an escape hatch, not a menu of options
- one term per concept, used consistently

The sweep's block in the report leads with contradictions and prints every class header even
when empty (`none`):

```
contradictions
  <artifact>:<line>  "<quoted phrase>"
    research/<file>.md:<line> — the guidance it contradicts, in a sentence or two.

gaps
  <artifact>  — <topic the guidance covers, cited to research/<file>.md:<line>>

skill-craft  skills/<name>
  mechanical: pass
  judgement: none
```

## 5. Write the report

`uatu/YYYY-MM-DD.md`. Under the title, copy the digest's **Mode** line and, if present, its
uatu 0.2 notice line. Then copy its CLI lines: `CLI:`, and where present `CLI update failed`,
`This session runs on` and `The installed CLI … behind`.

With a draft in `~/.cache/uatu/research/`, `### Research refreshes` comes next, outside the
cap below: per draft a `#### refresh <f>` with its trigger, the output of
`diff -u research/<f>.md ~/.cache/uatu/research/<f>.md` with `$HOME` written as `~` in its header, and why the change touches a claim.

Then **at most seven recommendations**, most valuable first. Fewer is better, and none is a
legitimate answer — a report that says "nothing to do" and shows the counts behind it did its
job.

Each recommendation carries three things, and is dropped if it cannot:

~~~markdown
### 1. Drop `/rubberduck` — unused for 30 days

**Evidence.** `~/.cache/uatu/digest.md` *Setup usage*: no invocation in the window;
`~/.claude/skills/rubberduck` still links it; last typed 2026-08-02 (`history.jsonl`).

**Edit.**

```sh
rm ~/.claude/skills/rubberduck
```

**Why it earns its cost.** Every installed skill is a name the human has to remember. This
one has not paid for its slot in a month.

**Second opinion.** proceed, High confidence. Best alternative: keep it for another month — it
loses, nothing suggests a use is coming.
~~~

### Second opinion

With at least one recommendation, a fresh agent judges them all before the report is written.
Manual ones and edits to other repos are included; refreshes and the monthly
`/doctor prompt-audit` reminder are not.

Write them, numbered, as drafted and with nothing on how they were found, to
`~/.cache/uatu/recommendations.md`. Its first line says where the UATU home, the digest and the
drafts that `refresh <f>` cites are. Start one `fable` subagent at `effort: high`, told to
follow `${CLAUDE_SKILL_DIR}/reviewer.md` for that file.

Then, per verdict:

- **proceed** — it goes out as written.
- **proceed-with-changes** — apply the findings you agree with, and give a reason for each you
  reject.
- **rethink** — it is always held back: no second round, no replacement, no pull request.
- **No verdict** — cut the file down to those, keeping their numbers, run the reviewer once
  more, then send each still without one out marked `no second opinion`.

Each recommendation that goes out ends with a **Second opinion.** part: verdict, confidence, the
best alternative and why it lost, then every finding you did not apply: a `proceed` one as it
stands, a rejected one with your reason. The public-repo rule above applies, so write it in your
own words.

### The rest of the report

Then the closing sections:

- **Policy** — the sweep's block, or its one line.
- **Research freshness** — each `research/*.md` date and age, marked `refresh waiting` when it
  has a draft.
- **Follow-ups** — recommendations from earlier reports that are neither done nor declined.
  Held back ones are left out.
- **Held back** — one line per rethink: the suggestion, the reviewer's reason, and your
  objection if you have one.
- **Noted** — tips from this run's new issues that map to no edit, one line each with
  the `inbox/<issue>.md:<line>` they came from; then the digest's new pages since last run,
  one line each. These are leads, never recommendations.
- **Dependencies** — when the digest has the section, its lines. Never recommendations.
- **Counts** — the history table's last rows, so a reader sees the trend without the digest.
- **Not looked at** — anything the digest or a `gh` or `glab` call could not reach this run.

Keep it short. A recommendation is a paragraph and a diff, not an essay.

In local mode every recommendation stays in full. In PR mode a recommendation whose diff edits
a file the home repo tracks becomes one pull request. From the home:

```sh
git fetch origin
git worktree add -b uatu/<report-stem>-<n>-<slug> <tmp> origin/main
```

`<report-stem>` is the report's file name without `.md`, so a same-day rerun cannot collide.
Then `cd <tmp>` as its own call, make the recommendation's edit there with the Edit tool, and
write the commit message and the PR body (Evidence, Why and Second opinion) to files in `<tmp>` with the Write
tool — model prose never goes inside shell quotes. The title is single-quoted:

```sh
git add <its files>
git commit -F <message file>
git push -u origin uatu/<report-stem>-<n>-<slug>
gh pr create --label uatu --title '<the recommendation's title>' --body-file <body file>
glab mr create --label uatu --title '<the recommendation's title>' --description-file <body file> --target-branch main --yes
```

Then `cd` back to the home and `git worktree remove <tmp>`. If any step fails, remove the
worktree, drop to local mode, and keep the recommendation in full. In the report, a
recommendation opened as a pull request is one line with its URL, verdict and confidence. A diff
into another repo, or a manual action, stays in full.

A draft whose state has no `pr:` line becomes one pull request the same way, when the home
repo tracks its note: branch `uatu/<report-stem>-refresh-<f>`, edit
`cp ~/.cache/uatu/research/<f>.md research/<f>.md`, title `refresh research/<f>`. Write its URL
to the state file as `pr: <url>` and add it to the refresh's entry in the report.

## 6. Hand over

In PR mode only, from the home:

```sh
git add uatu && git commit -m "uatu(<date>): <the one-line verdict>" -- uatu
```

Commit the report, `history.tsv`, `declined.md` and the converted `inbox/*.md` only. The
cache under `~/.cache/uatu/` never enters the repo; all of it but `research/` is regenerable.
Never push main; only `uatu/*` branches are pushed, and they branch from `origin/main`, so local
commits on main never reach a pull request.

If any recommendation, held back ones included, is marked **urgent** (only a detached link is
urgent), fire one notification:

```sh
osascript -e 'display notification "<what broke>" with title "uatu"'
```

Print the report's headline, the count of recommendations and of held back ones, and each pull
request's URL. In PR mode, stop here.

## 7. Ask (local mode)

Ask about each refresh, then each recommendation whose edit lies inside the home, with
AskUserQuestion: one question each, at most four per call, each with three options. A
recommendation's question includes its second opinion; ask nothing about held back ones.

For a refresh:

- **Apply** — `cp ~/.cache/uatu/research/<f>.md research/<f>.md`, then `rm` the draft.
- **Decline** — `rm` the draft. Nothing goes in `uatu/declined.md`.
- **Defer** — the draft stays, and the next run starts from it.

For a recommendation:

- **Apply** — make the report's edit exactly, with the Edit tool. If it does not apply, say so;
  the recommendation is deferred.
- **Decline** — one line in `uatu/declined.md`. The reason comes from the answer's note; if it
  gave none, ask for it once in chat.
  ```
  - 2026-09-08 · drop /rubberduck — used in bursts; a quiet month is not a dead skill.
  ```
- **Defer** — nothing is recorded, and the recommendation may come back. An unanswered
  question is a defer.

With nobody to answer — a scheduled run, `claude -p`, no AskUserQuestion — ask nothing: every
refresh and recommendation is deferred, no file is edited, no decline is written.

Commit nothing, even when the home is a git repo: an applied edit stays uncommitted, and the
next digest's drift check shows it. Print what was applied, declined and deferred, then stop.

## 8. When the human answers a pull request

A pull request is accepted by merging it, and declined by closing it with a comment that gives
the reason. The reason is the part that matters: it is what stops the next run from
re-proposing. A declined recommendation that never became a pull request gets one line in
`uatu/declined.md`, as in [7](#7-ask-local-mode). Closing a refresh pull request only drops
its draft.
