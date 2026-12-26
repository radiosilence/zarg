# zarg

Argument parsing for zsh scripts. Declare the interface once and get the parser, the error messages, `--help`, `--version`, and completions for zsh, fish and bash.

The completions are why it exists. A script needs a parser and a compdef, and written by hand the two drift apart as soon as a flag is added. Here both come from the same lines.

## Example

From [examples/backup](examples/backup):

```zsh
#!/usr/bin/env zsh
autoload +X -Uz zarg || exit 1

zarg backup 'Back up a directory'
zarg_flag -n --dry-run  'show what would be copied, copy nothing'
zarg_flag -v --verbose  'list every file'
zarg_opt  -c --compress 'compression to use'   default=zstd values='none gzip zstd'
zarg_opt  -k --keep     'how many to retain'   default=7 env=BACKUP_KEEP metavar=N
zarg_arg  source  'directory to back up'       required
zarg_arg  targets 'where to put it'            variadic default=/backup
zarg_go "$@"

(( dry_run )) && print -r -- '(dry run: nothing copied)'
print -r -- "source=$source  targets=(${(j:, :)targets})"
print -r -- "compress=$compress  keep=$keep"
```

```console
$ backup -n ~/Documents /nas/a --compress=gzip /nas/b -vk 30
(dry run: nothing copied)
source=/Users/you/Documents  targets=(/nas/a, /nas/b)
compress=gzip  keep=30

$ backup -c lzma ~/Documents
backup: --compress: 'lzma' is not one of: none gzip zstd
  try 'backup --help'

$ backup --dry-ru ~/Documents
backup: unknown option: --dry-ru
  did you mean '--dry-run'?
  try 'backup --help'

$ backup --help

  Back up a directory

  usage: backup [options] <source> [targets]...

  arguments:
    source                   directory to back up
    targets                  where to put it

  options:
    -n, --dry-run            show what would be copied, copy nothing
    -v, --verbose            list every file
    -c, --compress COMPRESS  compression to use (default: zstd)
    -k, --keep N             how many to retain (default: 7) ($BACKUP_KEEP)
    -h, --help               show this help
    --version                show version
    --completions SHELL      emit completions (zsh, fish, bash)
```

## Install

Load the plugin in `.zshrc`, with a plugin manager or from a clone, then export `FPATH`:

```zsh
source ~/src/zarg/zarg.plugin.zsh
export FPATH
```

Scripts inherit `FPATH`, which is how `autoload` finds zarg without a path in each one. A script that no zsh started, such as one run by cron, systemd or CI, needs `FPATH` set to zarg's `functions/` directory.

## Reference

| Function                                  | Purpose                                            |
| ----------------------------------------- | -------------------------------------------------- |
| `zarg <name> <description>`               | Start a declaration                                |
| `zarg_flag <short> <long> <help>`         | A flag: `0` or `1`                                 |
| `zarg_opt <short> <long> <help> [extras]` | An option that takes a value                       |
| `zarg_arg <name> <help> [extras]`         | A positional argument                              |
| `zarg_go "$@"`                            | Parse, and exit on an error or a built-in option   |
| `zarg_parse "$@"`                         | Parse and return, for functions, which cannot exit |

Extras are bare words or `key=value`:

| Extra            | On       | Meaning                                                         |
| ---------------- | -------- | --------------------------------------------------------------- |
| `default=V`      | opt, arg | The value when none is given                                    |
| `env=VAR`        | opt      | A variable that overrides the default; the command line wins    |
| `values='a b c'` | opt, arg | The values allowed, which completion offers                     |
| `complete=_fn`   | opt, arg | A zsh completion function; fish and bash complete files instead |
| `metavar=NAME`   | opt      | The placeholder in the help                                     |
| `required`       | arg      | An error if it is missing                                       |
| `variadic`       | arg      | Takes the rest, as an array; declare it last                    |

Each declaration sets a variable named after the long form, with dashes as underscores: `--dry-run` sets `$dry_run`, so a script can say `(( dry_run ))`. A name that zsh uses itself is refused. `--path` would set `$path`, which is `$PATH`, and every command after it would vanish.

Options and arguments can come in any order, as `--long value`, `--long=value`, `-s value`, `-svalue`, or `-nk` for two flags. After `--`, everything is an argument.

`--version` prints `$ZARG_VERSION` if the script sets it, or else describes the git checkout the script is in.

## Completions

`--completions zsh|fish|bash` prints them:

```sh
backup --completions zsh > ~/.zfunc/_backup
```

## Tests

```sh
zsh test.zsh
zsh check-completions.zsh examples/*
```

`check-completions.zsh` takes any scripts that use zarg, and has each shell parse the completions written for it.
