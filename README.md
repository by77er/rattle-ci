# rattle-ci

Set up Rattle on a fresh x86-64 Ubuntu runner. The action installs the compiler, AnTT and the matching source tree at `../ext/rattle/rattle`. Bazelisk reads the caller’s `.bazelversion`. Each library keeps its build targets and tests in its own workflow.

## Use it

Copy [examples/rattle.yml](examples/rattle.yml) to `.github/workflows/rattle.yml`. Replace the last two steps with the commands for your library. Update the pinned action SHA when you want a newer toolchain.

```yaml
steps:
  - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
    with:
      persist-credentials: false
  - uses: by77er/rattle-ci@055bb22fd995a7c4e0bbb23ca00652c174390b9e
  - run: bazel build //core:async_core //kit:async_kit //runtime:rattle_async
  - run: bazel test --test_output=errors //tests/...
```

Use `permissions: {contents: read}` and `runs-on: ubuntu-24.04`. No personal access token is needed. Run setup once per job. An existing sibling checkout is left untouched and setup fails.

## Proof modes

| `with.mode` | What happens |
| --- | --- |
| `prove` (default) | Bazel checks upstream logic and libraries from source as part of the caller’s build. Use a runner with at least 16 GiB of RAM. |
| `prechecked` | Downloads the pinned upstream proof results and sets `--define=checked=take`. This trusts the release for upstream logic and libraries. Bazel still checks your library’s proofs. |
| `antt` | Sets up standalone AnTT and skips Bazel. Use this for repositories such as rattle-wasm. |

Both Bazel modes set `--jobs=1` to limit memory use. Override it on the Bazel command line for larger runners. The action caches Bazelisk and downloaded repositories only. It does not share generated proofs or AnTT state across runs.

```yaml
- uses: by77er/rattle-ci@055bb22fd995a7c4e0bbb23ca00652c174390b9e
  with:
    mode: antt
- run: |
    for library in model compiler processor backend; do
      LIMIT=600 bash check.sh "$library"
    done
```

## Choosing checks

| Repository | Example commands after setup |
| --- | --- |
| rattle-args | `bash tests/all.sh` |
| rattle-async | `bazel build //core:async_core //kit:async_kit //runtime:rattle_async //examples/echo //examples/context`, then `bazel test //tests/...` |
| rattle-doc | `bazel build //core:doc_core //doc:rattle_doc` |
| rattle-grpc | `bash tests/all.sh`, then `bazel test //tests/protobuf/...` |
| rattle-h2 | `bash tests/all.sh` |
| rattle-observability | `bazel build //examples/server:server`, then `bazel run //core/tests` |
| rattle-service | `bazel build //...`, then `bazel test //...` |
| rattle-tls | `bazel build //tls:rattle_tls //examples/client:client.proved //examples/...` |
| rattle-transport | `bazel build //transport:rattle_transport` |

Install any extra tools a library’s own tests need in its workflow, such as Cargo or a curl build with HTTP/2 support.

## Updating the toolchain

[setup.sh](setup.sh) pins the [upstream source](https://github.com/anthropics/rattle) and checks the SHA-256 of each [unofficial release archive](https://github.com/suryarajendhran/rattle-builds/releases) before extracting it. Update the source revision and both archive digests together. The installed `rattle` and `antt` commands are on `PATH`. Later steps can also use `RATTLE` (the Rattle source directory), `ANTT` (the executable) and `ANTT_HOME` (the AnTT source directory).
