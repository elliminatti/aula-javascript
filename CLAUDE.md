# CLAUDE.md

Guidance for Claude Code (and other AI assistants) working in this repository.

## What this repository is

`aula-javascript` ("Introdução ao JavaScript") is teaching material for an
introductory JavaScript course. The audience is beginners: the code here exists
to be *read and understood*, not to be production-grade.

**Current state: the repository is empty.** As of the latest commit it contains
only `README.md` (two lines) and this file. There is no source code, no
`package.json`, no dependencies, no build step, no test suite, and no CI.

This matters for how you work here:

- Do not describe, reference, or "restore" files that do not exist. Read the
  tree before assuming a structure.
- Do not scaffold tooling (bundlers, linters, test runners, frameworks,
  TypeScript, a `package.json`) unless explicitly asked. The default for this
  project is plain, dependency-free JavaScript that a student can open and run.
- When the request is to add lesson material, add the lesson — not an
  infrastructure layer around it.

Keep this section accurate: once real structure lands, replace this description
with what is actually there.

## Language and audience conventions

- **Prose is Portuguese (pt-BR).** README, lesson text, comments explaining a
  concept, and commit messages follow the language of the existing README
  ("Introdução ao JavaScript"). Write new explanatory content in Portuguese
  unless the user asks otherwise.
- **Code identifiers may be Portuguese too.** For beginner material, names like
  `nome`, `idade`, `calcularMedia` are clearer to the audience than English.
  Follow whatever the surrounding lesson already uses; do not mix the two
  within one file.
- **Explain, don't compress.** Prefer the obvious version over the clever one.
  A `for` loop that a student can trace beats a chained
  `reduce`/`flatMap` one-liner, unless the lesson's topic *is* that method.
- Comment the *why* and the concept being taught. Beginner code earns a higher
  comment density than normal application code.

## Running the code

Node.js v22 and npm 10 are available in this environment. With no
`package.json`, run files directly:

```bash
node caminho/para/arquivo.js
```

Browser-facing lessons (DOM, events) should be a self-contained `.html` that
loads a sibling `.js` via `<script src="...">` — opened directly in a browser,
no server required. Avoid ES module `import`/`export` in browser lessons unless
the lesson is about modules, since `file://` + modules trips CORS.

If a lesson genuinely needs a dependency, raise it with the user first — adding
`node_modules` to a beginner course repo is a real cost, not a detail.

## Suggested layout for new material

Nothing below exists yet; it is the convention to follow when adding the first
files, so lessons stay browsable in order. If the user prefers a different
shape, theirs wins.

```
aulas/
  01-variaveis/
    aula.js          # o código da aula
    README.md        # explicação, exercícios (opcional)
  02-operadores/
  03-condicionais/
exercicios/
  01-.../
```

- Zero-padded numeric prefixes so directory listing matches lesson order.
- Lowercase, hyphen-separated, unaccented directory names (`03-condicionais`,
  not `03 - Condicionais`) to keep paths shell-friendly across platforms.
- One concept per directory; keep files small.

## Git workflow

- Remote: `https://github.com/elliminatti/aula-javascript`, default branch
  `main`.
- Work on a feature branch, never commit directly to `main`.
- Push with `git push -u origin <branch>`.
- Commit messages in Portuguese, imperative mood, describing the lesson added
  or changed — e.g. `Adiciona aula sobre estruturas de repeticao`.
- Do not open a pull request unless the user asks for one.

## Verification

There is no test suite to run. Before reporting a change complete:

- Execute every `.js` file you added or edited (`node arquivo.js`) and confirm
  it runs without errors and prints what the lesson claims it prints.
- Open browser lessons and confirm the page behaves as described, or say
  explicitly that you could not verify it.

Never claim a lesson works if you have not run it.
