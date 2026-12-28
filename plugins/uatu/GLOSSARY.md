# uatu glossary

**UATU home** — the folder uatu reads policy and research from and keeps its `uatu/` data in.
`~/.claude` unless `UATU_HOME` names another.

**Harness** — every repo `~/.claude` links into, the Claude Code runtime it runs on, and
upstream. A repo's own product work is outside it.

**Local mode** — the human answers each recommendation in the session that wrote the report.
uatu never commits in it.

**PR mode** — each recommendation that edits the home becomes a pull request labelled `uatu`.
Merging accepts it; closing it declines it, except a Refresh, whose closing only drops the draft.

**Research note** — a `research/*.md` file uatu judges policy against.
_Avoid_: research file.

**Refresh** — a draft of a research note, rewritten because its sources moved, waiting for
approval.

**Recommendation** — one proposed change, with its evidence, its exact edit and why it earns its
cost. At most seven per report.

**Second opinion** — a fresh agent's verdict on a Recommendation before it goes out: proceed,
proceed-with-changes or rethink, with its confidence and the best alternative that lost.

**Held back** — a Recommendation judged rethink. It opens no pull request and keeps one line in
the report. Not a Decline: it may return with new evidence or a different fix.

**Decline** — the human rejecting a recommendation, with a reason. A declined recommendation is
not proposed again unless new evidence overturns the reason. Declining a Refresh records nothing.

**Defer** — the human leaving a recommendation or Refresh unanswered. Nothing is recorded; it may come back.
