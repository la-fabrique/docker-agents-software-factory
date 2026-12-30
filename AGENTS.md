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

Give the YAML file of an agent the same name as its folder: `agents/<name>/<name>.yaml`.

Edit shared skills in `skills/` only. Never edit the copies in `agents/<name>/.agents/skills/`. After a change in
`skills/` or in the skill list of an agent, run `scripts/sync-skills.py`. Commit the copies with the change.
