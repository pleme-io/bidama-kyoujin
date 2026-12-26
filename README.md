# bidama-kyoujin

kyoujin (強靭): resilience — how many times a caller may ask in a while, and what is said when it asks too often

kyoujin (強靭): a blue bidama: resilience — how many times a caller may ask in a while, and what is said when it asks too often

## Use

In a project's Bluefile:

```
source("bidama-kyoujin", "github:pleme-io/bidama-kyoujin", "bidamas")
```

Then run `blue lock .` and load it from a `.b` file:

```
use("kyoujin", ...)
```

## Develop

```
nix flake check
BLUE_PATH=bidamas blue test bidamas/kyoujin/kyoujin.b
```

`nix flake update blue` takes a new blue.

## Regenerate

The locks and the catalogue are generated, never edited:

```
blue lock . bidamas/*/
nix flake lock
nix run .#regen
```

`bidamas/`, `heni/`, `gen/test-beside.baseline`, `Bluefile.lock` and `flake.lock` belong to this repository; every other file is rendered by repo-forge from this repository's `(defrepo bidama-kyoujin ...)` row in pleme-io/repo-forge `repos.lisp`; `repo-forge check --catalog repos.lisp --only bidama-kyoujin` says where it drifted.

## History

Split from pleme-io/blue's `bidamas/kyoujin` with its history.
