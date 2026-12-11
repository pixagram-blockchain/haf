# HAF with the pixacore 1.31.0 node (hardfork 31)

What an application that reads HAF sees once HAF is built with pixacore 1.31.0, the node of
hardfork 31 (21 December 2026, 12:00 UTC).

HAF pins pixacore 1.31.1, which is 1.31.0 with a build fix: the full build of 1.31.0, the one the
Docker image makes, did not compile. Nothing an application sees differs between the two. The image
is `pixadock/pixagram-haf:1.31.1`, built and checked by `.github/workflows/docker-image.yml`.

## Operation types

| id | name | |
|----|------|---|
| 37 | `hive::protocol::nft_operation` | was `reset_account_operation`, which no node ever accepted: no block holds one |
| 93 | `hive::protocol::nft_sold_operation` | virtual, new |
| 94 | `hive::protocol::nft_royalty_operation` | virtual, new |

A new database gets these rows from the node. A database kept through the upgrade gets them when the
extension is updated (`operation_types_update.sql`): the node fills `hafd.operation_types` only once,
when the table is empty.

## The NFT operations

`nft_operation` holds the account that signs and one action:

```json
{"type": "nft_operation", "value": {"account": "alice",
  "action": {"type": "nft_list", "value": {"author": "alice", "permlink": "my-artwork", "edition": 0,
    "price": {"amount": "10000", "precision": 3, "nai": "@@000000013"},
    "expiration": "1969-12-31T23:59:59", "extensions": []}},
  "extensions": []}}
```

The actions are `nft_mint`, `nft_list`, `nft_unlist`, `nft_buy` and `nft_transfer`. A sale is reported by
the two virtual operations: `nft_sold_operation` (seller, buyer, author, permlink, edition, price, royalty)
and, when a royalty is due, `nft_royalty_operation` (creator, seller, buyer, permlink, edition, royalty).

As typed operations they are `hive.nft_operation`, `hive.nft_sold_operation` and
`hive.nft_royalty_operation`. The `action` column is a `hive.nft_action`, with one column for each
action and only the one that was signed filled:

```sql
select (o.body::hafd.operation::hive.nft_operation).account,
       ((o.body::hafd.operation::hive.nft_operation).action).nft_list
from hive.operations_view o where o.op_type_id = 37;
```

`hive.get_impacted_accounts` and `hive.get_impacted_balances` know the three operations. A mint moves
its fee from the minter to `null`; a sale takes the price from the buyer and gives the seller the price
less the royalty; the royalty goes to the creator. An offer, a purchase, a transfer and a withdrawal
move nothing by themselves: the purchase is paid by the `nft_sold_operation` that follows it.

### An offer that never expires

The expiration of such an offer is the largest time an operation can hold, 2106-02-07 06:28:15. The
node writes every time after 2038-01-19 03:14:07 as the time 2^32 seconds earlier, so in JSON this one
reads `"1969-12-31T23:59:59"`, and HAF's JSON is the node's. The typed operation holds the time itself:

| | an offer that never expires |
|---|---|
| `body`, `body_value` (JSON) | `"expiration": "1969-12-31T23:59:59"` |
| `hive.nft_list.expiration` (timestamp) | `2106-02-07 06:28:15` |

An application that reads the JSON treats a time before 1970 as that time plus 4294967296 seconds.

## Fields named after Pixa

The node names the PXS and PIXA fields of operations after Pixa. HAF stores the JSON the node wrote
when the block was synced (`hafd.operations.body_value`), so:

* a database synced anew with the 1.31.0 node holds Pixa's names in every block;
* a database kept through the upgrade holds Hive's names in the blocks synced before it and Pixa's
  names in the blocks synced after it.

| Hive's name | written by the 1.31.0 node |
|---|---|
| `percent_hbd` | `percent_pxs` |
| `reward_hive`, `reward_hbd` | `reward_pixa`, `reward_pxs` |
| `hbd_amount`, `hive_amount` | `pxs_amount`, `pixa_amount` |
| `hbd_payout`, `hive_payout` | `pxs_payout`, `pixa_payout` |
| `hbd_out`, `hive_vested` | `pxs_out`, `pixa_vested` |
| `hive_amount_in`, `hbd_amount_out` | `pixa_amount_in`, `pxs_amount_out` |
| `hbd_transferred`, `hive_transferred`, `total_hive_from_vests` | `pxs_transferred`, `pixa_transferred`, `total_pixa_from_vests` |
| `is_saved_into_hbd_balance` | `is_saved_into_pxs_balance` |
| `hbd_interest_rate` (in the chain properties of `witness_update`, `pow`, `pow2`) | `pxs_interest_rate` |

* An application that reads `body` or `body_value` by key reads both names
  (`coalesce(body_value->'pxs_payout', body_value->'hbd_payout')`).
* JSON given to HAF (`body::hafd.operation`, and through it the typed operations,
  `hive.get_impacted_balances` and the state providers) is read with either name. Both names together
  are accepted only when they hold the same value.
* The typed operations keep their columns: `(body::hafd.operation::hive.author_reward_operation).hbd_payout`
  is the PXS paid, whichever way the JSON is spelled. `hive.process_operation` gives the same value.
* The keys of `witness_set_properties` (`hbd_interest_rate`, `hbd_exchange_rate`) are data inside the
  signed operation and stay as they were signed.
* The columns of `hafd.blocks` (`hbd_interest_rate`, `current_hbd_supply`, ...) are not changed.

In legacy style (`hive.get_legacy_style_operation`) amounts read `1.000 PIXA` and `1.000 PXS`.
