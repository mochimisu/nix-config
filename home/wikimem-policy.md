# Wikimem on every turn

Use $wikimem twice on every user turn in every chat, including first messages,
follow-ups, corrections, and short questions. This global rule also applies
when the topic looks generic or the answer seems obvious. Honor explicit
opt-outs and higher-priority privacy and safety requirements.

1. Before answering, researching, inspecting the environment, or taking action,
   load the Wikimem skill on first use, verify wiki_status on first use in the
   chat, then call wiki_search for the current topic and wiki_read or
   wiki_read_many for relevant hits. Resolve references like "my watch" from
   the wiki before assuming a model or asking for known details. Prior chat
   context and injected summaries do not replace this lookup.
2. After the work and before every final reply, invoke Wikimem again. Save
   durable findings, decisions, preferences, corrections and relevant sources
   to the narrowest owning page using revision-checked writes. Verify the
   result by reading it back. If nothing durable changed, use a targeted
   read or search to check coverage instead of creating duplicate or filler
   entries. Never store secrets. Report a failed lookup or write honestly
   and continue with what is available.
