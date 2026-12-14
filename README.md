# Pixagram HAF

HAF (the Hive Application Framework) for [Pixagram](https://pixagram.com), the pixel-art blockchain
forked from [Hive](https://hive.io). HAF runs a Pixagram node with a plugin, the SQL serializer, that
writes every block, transaction and operation into PostgreSQL as it arrives. Applications then read
the chain with SQL instead of polling a node, and HAF rewinds their data on its own when a block is
forked out.

On Pixagram, HAF is the database under the social and NFT APIs: [Pixamind](https://github.com/pixagram-blockchain/pixamind)
indexes it to serve `bridge.*` and the rest of the social API that Hivemind serves on Hive.

- Docker image: `pixarex/haf:<version>`, currently `pixarex/haf:1.31.1`
- Docs: https://pixa.org/wiki/

## Where it fits

| Repository | What it is | Image |
|---|---|---|
| [pixacore](https://github.com/pixagram-blockchain/pixacore) | The blockchain node, `hived`. HAF builds it from the `hive` submodule | `pixarex/pixacore` |
| **haf** (this repository) | That node plus the SQL serializer, PostgreSQL 17 and the `hive_fork_manager` extension | `pixarex/haf` |
| [pixamind](https://github.com/pixagram-blockchain/pixamind) | Indexer and social API that replaces Hivemind. It runs as an application inside HAF's database | `pixarex/pixamind` |
| [pixa-node-api](https://github.com/pixagram-blockchain/pixa-node-api) | The Docker Compose setup of a public API node: pixacore, HAF, Pixamind, Jussi and Caddy | |

A witness does not need HAF: [pixa-node-witness](https://github.com/pixagram-blockchain/pixa-node-witness)
runs pixacore alone.

## Versions

The image is tagged with the version of the node it holds, so `pixarex/haf:1.31.1` holds the node of
`pixarex/pixacore:1.31.1`. Run the two at the same version. The `mainnet` tag follows the current
mainnet release.

| Version | Image | Notes |
|---|---|---|
| 1.31.1 | `pixarex/haf:1.31.1` | The node of hardfork 31, which activates on **21 December 2026 at 12:00 UTC**. Adds the NFT operations; see [doc/pixa_node_1.31.0.md](doc/pixa_node_1.31.0.md) for what applications see |
| up to 1.30.1 | `pixadock/pixagram-haf` | Published under the old name. Same image, older node |

The data directory keeps its old name: in pixa-node-api it is `pixagram-haf/`, mounted at
`/home/hived/datadir`. It holds the node's `blockchain/` and PostgreSQL's `haf_db_store/`. To override
PostgreSQL settings, put a `.conf` file in `pixagram-haf/haf_postgresql_conf.d/`. The defaults are
sized for full Hive (16 GB of shared buffers), so a machine with less than about 24 GB of RAM has to
lower them; pixa-node-api's README shows how.

## Run it

Use [pixa-node-api](https://github.com/pixagram-blockchain/pixa-node-api). It sets up the data
directory, the PostgreSQL roles Pixamind needs (`PG_ACCESS`), the open-file limits and the health
check, and starts HAF after pixacore so it can sync from it.

The image's entrypoint, `/home/hived/docker_entrypoint.sh`, creates the database on first start,
starts PostgreSQL (database `haf_block_log`, port 5432) and then the node. It reads these variables,
among others:

| Variable | Default | |
|---|---|---|
| `DATADIR` | `/home/hived/datadir` | Node and database data |
| `HTTP_PORT`, `WS_PORT`, `P2P_PORT` | `8091`, `8090`, `2001` | The node's ports. pixa-node-api uses `7778`, `8092` and `2002` |
| `PG_ACCESS` | apps and pghero from `172.0.0.0/8` | Lines written to `pg_hba.conf` |
| `HIVED_UID` | `1000` | The uid the node runs as |

**`HIVED_UID` with a value other than 1000 does not work in 1.31.1.** The entrypoint printed that it
remapped the user, but the node kept uid 1000 and failed on a data directory owned by another user.
The fix ([#7](https://github.com/pixagram-blockchain/haf/pull/7)) is merged on `main` but is in no
released image yet; it ships with the first release after hardfork 31. Until then, give the data
directory to uid 1000, as pixa-node-api's `init_permissions` service does.

## Build

```bash
git clone --recursive https://github.com/pixagram-blockchain/haf.git
cd haf
docker build --target=instance -t haf:local .
```

`--recursive` brings the `hive` submodule, which is pixacore at the pinned commit. The full build
compiles the node and the extension and takes a long time and a lot of disk.
The base images come from Docker Hub mirrors under `pixadock/`, so a build never touches Hive's
registry.

To build against a newer pixacore, move the submodule and commit it:

```bash
git -C hive fetch origin && git -C hive checkout <pixacore commit or tag>
git add hive && git commit -m "Pin pixacore <version>"
```

## Release

[`.github/workflows/docker-image.yml`](.github/workflows/docker-image.yml) builds the image and checks
it: the node inside must be a mainnet build of the pinned pixacore commit, the extension must carry
this commit's name, and a first start on an empty data directory must create the database and open
it. It runs on:

| Event | What happens |
|---|---|
| A pull request that changes what the image is built from | Builds and checks. Pushes nothing |
| A published GitHub release | Builds, checks and pushes `pixarex/haf:<version>`, then moves `mainnet` to it unless the release is a pre-release |
| A manual run (Actions, then *Docker image*, then *Run workflow*) | Builds and checks. Pushes only with `push` ticked, and moves `mainnet` only with `mainnet` ticked as well |

Merging to `main` publishes nothing. To release:

1. Pin the pixacore version in `hive` and merge it.
2. Publish a GitHub release whose tag is `v` plus the node's version, for example `v1.31.1`. The
   workflow fails if the tag and the node disagree.
3. Check that `pixarex/haf:<version>` is on Docker Hub, then move pixa-node-api to it.

Pushing needs the secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` (a token that can write to
`pixarex/haf`), set on this repository or the organization. The workflow checks them before the long
build, so a missing or read-only token fails before anything is compiled.

## Building an application on HAF

HAF's SQL interface is the same as Hive's, so Hive's documentation applies:

- [doc/HAF_Overview.md](doc/HAF_Overview.md): how HAF works (upstream's README)
- [src/hive_fork_manager/Readme.md](src/hive_fork_manager/Readme.md): the `hive` schema and the API applications use
- [src/sql_serializer/README.md](src/sql_serializer/README.md): the plugin that fills the database
- [doc/HAF_Detailed_Deployment.md](doc/HAF_Detailed_Deployment.md): building and deploying by hand

What differs on Pixagram are the operations: from 1.31 the chain has NFT operations (ids 37, 93 and 94),
described in [doc/pixa_node_1.31.0.md](doc/pixa_node_1.31.0.md).

## Credits

This is a fork of [HAF](https://gitlab.syncad.com/hive/haf), developed by the Hive community and
[Syncad](https://gitlab.syncad.com/hive). The changes for Pixagram are the pinned node, the base image
mirrors, PostgreSQL 17, the entrypoint fixes and the GitHub release workflow. Provided as is, without
warranty.
