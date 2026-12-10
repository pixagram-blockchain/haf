-- Pixa: the NFT operations of pixacore 1.31.0 (hardfork 31) through HAF's functions:
-- nft_operation (37) and the virtual operations nft_sold_operation (93) and nft_royalty_operation (94).

CREATE OR REPLACE PROCEDURE haf_admin_test_given()
LANGUAGE 'plpgsql'
AS
$BODY$
BEGIN
  -- operations as hive.process_operation takes them: any row with op_type_id and body_value
  CREATE TABLE public.nft_ops( id INT, op_type_id SMALLINT, body_value JSONB );
  CREATE TABLE public.nft_seen( id INT, what TEXT );

  INSERT INTO public.nft_ops VALUES
    ( 1, 37, '{"account": "alice","action": {"type": "nft_mint","value": {"permlink": "my-artwork","editions": 5,"royalty": 1000,"license": "PIXA_LICENSE/1.0","fee": {"amount": "5000","nai": "@@000000013","precision": 3},"extensions": []}},"extensions": []}' ),
    ( 2, 37, '{"account": "alice","action": {"type": "nft_list","value": {"author": "alice","permlink": "my-artwork","edition": 0,"price": {"amount": "10000","nai": "@@000000013","precision": 3},"expiration": "1969-12-31T23:59:59","extensions": []}},"extensions": []}' ),
    ( 3, 37, '{"account": "bob","action": {"type": "nft_buy","value": {"author": "alice","permlink": "my-artwork","edition": 0,"price": {"amount": "10000","nai": "@@000000013","precision": 3},"extensions": []}},"extensions": []}' ),
    ( 4, 93, '{"seller": "bob","buyer": "carol","author": "alice","permlink": "my-artwork","edition": 1,"price": {"amount": "75000","nai": "@@000000013","precision": 3},"royalty": {"amount": "7500","nai": "@@000000013","precision": 3}}' ),
    ( 5, 94, '{"creator": "alice","seller": "bob","buyer": "carol","permlink": "my-artwork","edition": 1,"royalty": {"amount": "7500","nai": "@@000000013","precision": 3}}' ),
    ( 6, 37, '{"account": "carol","action": {"type": "nft_transfer","value": {"author": "alice","permlink": "my-artwork","edition": 1,"to": "null","extensions": []}},"extensions": []}' ),
    ( 7, 37, '{"account": "alice","action": {"type": "nft_unlist","value": {"author": "alice","permlink": "my-artwork","edition": 0,"extensions": []}},"extensions": []}' );
END;
$BODY$
;

CREATE OR REPLACE PROCEDURE haf_admin_test_when()
LANGUAGE 'plpgsql'
AS
$BODY$
BEGIN
  -- one function for each type of operation; made here because an update of the extension drops what refers to its types
  CREATE FUNCTION public.on_nft( op public.nft_ops, o hive.nft_operation ) RETURNS VOID LANGUAGE sql AS
  $$ INSERT INTO public.nft_seen VALUES ( op.id, concat_ws( ' ', 'action of', o.account,
       CASE WHEN (o.action).nft_mint IS NOT NULL THEN 'mint ' || ((o.action).nft_mint).editions
            WHEN (o.action).nft_list IS NOT NULL THEN 'list until ' || ((o.action).nft_list).expiration
            WHEN (o.action).nft_unlist IS NOT NULL THEN 'unlist ' || ((o.action).nft_unlist).edition
            WHEN (o.action).nft_buy IS NOT NULL THEN 'buy at ' || (((o.action).nft_buy).price).amount
            WHEN (o.action).nft_transfer IS NOT NULL THEN 'transfer to ' || ((o.action).nft_transfer)."to" END ) ) $$;
  CREATE FUNCTION public.on_nft( op public.nft_ops, o hive.nft_sold_operation ) RETURNS VOID LANGUAGE sql AS
  $$ INSERT INTO public.nft_seen VALUES ( op.id, concat_ws( ' ', 'sold by', o.seller, 'to', o.buyer, 'at', (o.price).amount, 'royalty', (o.royalty).amount ) ) $$;
  CREATE FUNCTION public.on_nft( op public.nft_ops, o hive.nft_royalty_operation ) RETURNS VOID LANGUAGE sql AS
  $$ INSERT INTO public.nft_seen VALUES ( op.id, concat_ws( ' ', 'royalty of', (o.royalty).amount, 'to', o.creator, 'for copy', o.edition ) ) $$;

  PERFORM hive.process_operation( o, 'public', 'on_nft' ) FROM public.nft_ops o ORDER BY o.id;
END;
$BODY$
;

CREATE OR REPLACE PROCEDURE haf_admin_test_then()
LANGUAGE 'plpgsql'
AS
$BODY$
DECLARE
  __op JSONB;
  __seen TEXT;
BEGIN
  -- hive.process_operation gives each operation to the function made for its type, the action of an
  -- nft_operation included, and the expiration of an offer that never expires as the time it is
  SELECT string_agg( s.id || ': ' || s.what, E'\n' ORDER BY s.id ) INTO __seen FROM public.nft_seen s;
  ASSERT __seen = concat_ws( E'\n',
      '1: action of alice mint 5',
      '2: action of alice list until 2106-02-07 06:28:15',
      '3: action of bob buy at 10000',
      '4: sold by bob to carol at 75000 royalty 7500',
      '5: royalty of 7500 to alice for copy 1',
      '6: action of carol transfer to null',
      '7: action of alice unlist 0' ), format( 'hive.process_operation gave: %s', __seen );

  -- JSON in, the same JSON out: what an application reads in `body` is what the node writes
  FOR __op IN
    SELECT jsonb_build_object( 'type', CASE o.op_type_id WHEN 37 THEN 'nft_operation' WHEN 93 THEN 'nft_sold_operation' ELSE 'nft_royalty_operation' END, 'value', o.body_value )
    FROM public.nft_ops o
  LOOP
    ASSERT ( SELECT __op::hafd.operation::jsonb = __op ), format( 'JSON changed on the way: %s became %s', __op, __op::hafd.operation::jsonb );
  END LOOP;

  -- the accounts an operation touches, as account history and the applications get them
  ASSERT ( SELECT array_agg( a ORDER BY a ) FROM hive.get_impacted_accounts( '{"type": "nft_operation","value": {"account": "alice","action": {"type": "nft_mint","value": {"permlink": "my-artwork","editions": 5,"royalty": 1000,"license": "","fee": {"amount": "5000","nai": "@@000000013","precision": 3},"extensions": []}},"extensions": []}}'::jsonb::hafd.operation ) a ) = ARRAY[ 'alice' ], 'accounts of a mint';
  ASSERT ( SELECT array_agg( a ORDER BY a ) FROM hive.get_impacted_accounts( '{"type": "nft_operation","value": {"account": "carol","action": {"type": "nft_transfer","value": {"author": "alice","permlink": "my-artwork","edition": 1,"to": "dave","extensions": []}},"extensions": []}}'::jsonb::hafd.operation ) a ) = ARRAY[ 'carol', 'dave' ], 'accounts of a gift';
  ASSERT ( SELECT array_agg( a ORDER BY a ) FROM hive.get_impacted_accounts( '{"type": "nft_sold_operation","value": {"seller": "bob","buyer": "carol","author": "alice","permlink": "my-artwork","edition": 1,"price": {"amount": "75000","nai": "@@000000013","precision": 3},"royalty": {"amount": "7500","nai": "@@000000013","precision": 3}}}'::jsonb::hafd.operation ) a ) = ARRAY[ 'alice', 'bob', 'carol' ], 'accounts of a sale';
  ASSERT ( SELECT array_agg( a ORDER BY a ) FROM hive.get_impacted_accounts( '{"type": "nft_royalty_operation","value": {"creator": "alice","seller": "bob","buyer": "carol","permlink": "my-artwork","edition": 1,"royalty": {"amount": "7500","nai": "@@000000013","precision": 3}}}'::jsonb::hafd.operation ) a ) = ARRAY[ 'alice', 'bob' ], 'accounts of a royalty';

  -- the balances an operation moves, as the node reports them: the fee of a mint leaves the minter for null,
  -- a sale takes the price from the buyer and gives the seller the price less the royalty, the creator the royalty
  ASSERT ( SELECT string_agg( format( '%s %s %s', b.account_name, b.amount, b.asset_symbol_nai ), '; ' ORDER BY b.account_name )
           FROM public.nft_ops o, hive.get_impacted_balances( jsonb_build_object( 'type', 'nft_operation', 'value', o.body_value )::hafd.operation, FALSE ) b
           WHERE o.id = 1 ) = 'alice -5000 13; null 5000 13', 'balances moved by a mint';
  ASSERT ( SELECT string_agg( format( '%s %s %s', b.account_name, b.amount, b.asset_symbol_nai ), '; ' ORDER BY b.account_name )
           FROM public.nft_ops o, hive.get_impacted_balances( jsonb_build_object( 'type', 'nft_sold_operation', 'value', o.body_value )::hafd.operation, FALSE ) b
           WHERE o.id = 4 ) = 'bob 67500 13; carol -75000 13', 'balances moved by a sale';
  ASSERT ( SELECT string_agg( format( '%s %s %s', b.account_name, b.amount, b.asset_symbol_nai ), '; ' ORDER BY b.account_name )
           FROM public.nft_ops o, hive.get_impacted_balances( jsonb_build_object( 'type', 'nft_royalty_operation', 'value', o.body_value )::hafd.operation, FALSE ) b
           WHERE o.id = 5 ) = 'alice 7500 13', 'balance moved by a royalty';
  ASSERT ( SELECT count(*) FROM public.nft_ops o, hive.get_impacted_balances( jsonb_build_object( 'type', 'nft_operation', 'value', o.body_value )::hafd.operation, FALSE ) b
           WHERE o.id IN ( 2, 3, 6, 7 ) ) = 0, 'an offer, a purchase, a transfer and a withdrawal move no balance by themselves';

  -- an operation of a type that is not known is refused, as before
  BEGIN
    PERFORM hive.process_operation( o, 'public', 'on_nft' ) FROM ( SELECT 8 AS id, 95::SMALLINT AS op_type_id, '{}'::JSONB AS body_value ) o;
    RAISE EXCEPTION 'operation type 95 was taken' USING ERRCODE = 'assert_failure';
  EXCEPTION WHEN raise_exception THEN
    NULL;
  END;
END;
$BODY$
;
