# Writing agents and skills

Write all instructions (`agents/`, `skills/`) in simplified English. Models and non-native readers both
understand it better, and it costs fewer tokens.

- Use short, common words. No idioms, no figures of speech.
- Give one instruction per sentence. Keep sentences under 20 words when you can.
- Use the imperative and the active voice: "Run the tests", not "The tests should be run".
- Use one word for one thing. Do not switch between synonyms.
- Say each rule once. Give a reason only when it changes what the reader does.
- Keep technical terms, commands and names exact.
- Never drop a rule, a condition or an exception to make a text shorter.

A skill `description` is always in context. Say what the skill does and when to use it, in two or three short
sentences. Put the method in the body.

## Design principles

These principles apply to every agent, skill and script.

**Fail fast**

- Check the inputs, settings and tools before any other work. Run the cheapest check first.
- If a check fails, stop at once. Give the exact reason and how to fix it.
- Do not add a fallback that hides a missing prerequisite.

**KISS**

- Choose the simplest design that does the job.
- Add an agent, a skill, a tool or an option only when a current need requires it.

**Scripts before the model**

- If a step always gives the same result for the same input, put it in a script. Examples: clone, filter, count,
  parse, check a format.
- Use the model only for steps that need judgment.
- Group several tool calls in one script, as Code Mode does. Intermediate results then stay out of the context.
- Make the script print only what the model needs, in a short and stable format.
- Make the script exit with a non-zero code and a clear message when it fails.

## File rules

Give the YAML file of an agent the same name as its folder: `agents/<name>/<name>.yaml`.

Edit shared skills in `skills/` only. Never edit the copies in `agents/<name>/.agents/skills/`. After a change in
`skills/` or in the skill list of an agent, run `scripts/sync-skills.py`. Commit the copies with the change.
