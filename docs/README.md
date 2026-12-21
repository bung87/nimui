# nimui docs

Short by design. Learn from the **explorer examples**, look things up in the **generated references**.

| want | read |
|---|---|
| a first app, build commands | [USAGE.md](USAGE.md) (1 page) |
| how a component is used | [EXAMPLES.md](EXAMPLES.md): every explorer view -> its XML and code-behind |
| what a component looks like / does on hover, down, disabled | [DEFAULT_CSS.md](DEFAULT_CSS.md) (rules + theme variables) |
| a function, property or type | [API.md](API.md) (exported symbols per module; `grep -n '\*\*Button\*\*' docs/API.md`) |
| event names and handler types | [EVENTS.md](EVENTS.md) |
| tables / editable cells / row header | [TABLES.md](TABLES.md) |
| syntax highlighting | [TEXT_STYLING.md](TEXT_STYLING.md) |
| several native windows | [MULTIWINDOW.md](MULTIWINDOW.md) |
| theme recipes (full-bleed tabs, splitters) | [THEMING_NOTES.md](THEMING_NOTES.md) |
| native vs browser differences | [BACKENDS.md](BACKENDS.md) |
| design, tools | [ARCHITECTURE.md](ARCHITECTURE.md), [TOOLS.md](TOOLS.md) |
| AI assistants | [../skills/nimui/SKILL.md](../skills/nimui/SKILL.md) |

`API.md`, `EVENTS.md`, `DEFAULT_CSS.md`, `EXAMPLES.md` are generated from the source: `python3 tools/docs/gen_docs.py`
(`tools/docs/check_docs.sh` also compiles the code of the AI skill so it cannot drift).
