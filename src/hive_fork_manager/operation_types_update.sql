-- Migration: the operation numbers pixacore 1.31.0 (hardfork 31) changed.
-- hived writes hafd.operation_types once, when it initializes an empty database (`ON CONFLICT DO NOTHING`),
-- so a database kept through the upgrade of the node has to be told:
--   37 is nft_operation (it was reset_account_operation, which no chain ever used),
--   93 and 94 are the virtual operations nft_sold_operation and nft_royalty_operation.
-- Both statements look for the rows an earlier node wrote and are idempotent. A table that is empty stays
-- empty: hived takes it as "database not initialized" and fills it itself.

UPDATE hafd.operation_types
SET name = 'hive::protocol::nft_operation'
WHERE id = 37 AND name = 'hive::protocol::reset_account_operation';

INSERT INTO hafd.operation_types( id, name, is_virtual )
SELECT new_types.id, new_types.name, TRUE
FROM ( VALUES ( 93, 'hive::protocol::nft_sold_operation' ), ( 94, 'hive::protocol::nft_royalty_operation' ) ) AS new_types( id, name )
WHERE EXISTS ( SELECT 1 FROM hafd.operation_types WHERE id = 92 AND name = 'hive::protocol::declined_voting_rights_operation' )
ON CONFLICT DO NOTHING;
