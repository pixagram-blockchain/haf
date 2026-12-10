-- Pixa: the node (pixacore 1.31.0) names the PXS and PIXA fields of operations after Pixa in JSON
-- (pxs_amount, reward_pixa, percent_pxs, ...) and still reads the names Hive gave them (hbd_amount,
-- reward_hive, percent_hbd, ...). HAF follows: it writes the node's names, reads both, and its typed
-- operations keep the columns they have always had.

CREATE OR REPLACE PROCEDURE haf_admin_test_given()
LANGUAGE 'plpgsql'
AS
$BODY$
BEGIN
  -- one operation of every type that holds a renamed field, written with Hive's names;
  -- every renamed field holds a value of its own, none of them the default
  CREATE TABLE public.named_ops( id INT, op_type_id SMALLINT, type_name TEXT, body_value JSONB );
  CREATE TABLE public.named_fields( type_name TEXT, holder TEXT[], hive_name TEXT, pixa_name TEXT );
  CREATE TABLE public.named_seen( id INT, o JSONB );

  INSERT INTO public.named_ops VALUES
    ( 11, 11, 'witness_update_operation', '{"owner":"ihashfury","url":"https://steemit.com/witness-category/@ihashfury/ihashfury-witness-thread","block_signing_key":"PIX8aUs6SGoEmNYMd3bYjE1UBr6NQPxGWmTqTdBaxJYSx244edSB2","props":{"account_creation_fee":{"amount":"100000","precision":3,"nai":"@@000000021"},"maximum_block_size":131072,"hbd_interest_rate":1234},"fee":{"amount":"0","precision":3,"nai":"@@000000021"}}' ),
    ( 14, 14, 'pow_operation', '{"worker_account":"dark","block_id":"000004433bd4602cf5f74dbb564183837df9cef8","nonce":60,"work":{"worker":"PIX5QPFyb4ANmtoaubh4iEtDd1DJvx5jxJYKbFtLExdVjKdGkQo44","input":"fece42ada3ac23101e3c4ee18f6eccc69d6f8710c7b29b496e0a7ad0c128af2c","signature":"2018233fbb20c9a8543604b8edf7ff1ff1bbea22c52a1eabf9592c0316909c4e080d5b4b1ea1a66a7024de10ec3c2b1dbff8c696bfccdee78aca4d560430d33964","work":"0d8423b0fa3d87ed8c3f8dd9c0f79884da8966a1fd1501b27212918f15dfb72e"},"props":{"account_creation_fee":{"amount":"100000","precision":3,"nai":"@@000000021"},"maximum_block_size":131072,"hbd_interest_rate":1235}}' ),
    ( 19, 19, 'comment_options_operation', '{"author":"freebornangel","permlink":"it-s-an-info-war-bad-no-info-you-lose","max_accepted_payout":{"amount":"1000000000","precision":3,"nai":"@@000000013"},"percent_hbd":5000,"allow_votes":true,"allow_curation_rewards":true,"extensions":[]}' ),
    ( 27, 27, 'escrow_transfer_operation', '{"from":"siol","to":"james","hbd_amount":{"amount":"1001","precision":3,"nai":"@@000000013"},"hive_amount":{"amount":"1002","precision":3,"nai":"@@000000021"},"escrow_id":23456789,"agent":"fabien","fee":{"amount":"100","precision":3,"nai":"@@000000013"},"json_meta":"{}","ratification_deadline":"2017-02-26T11:22:39","escrow_expiration":"2017-02-28T11:22:39"}' ),
    ( 29, 29, 'escrow_release_operation', '{"from":"anonymtest","to":"someguy123","agent":"xtar","who":"xtar","receiver":"someguy123","escrow_id":72526562,"hbd_amount":{"amount":"1003","precision":3,"nai":"@@000000013"},"hive_amount":{"amount":"1004","precision":3,"nai":"@@000000021"}}' ),
    ( 30, 30, 'pow2_operation', '{"work":{"type":"pow2","value":{"input":{"worker_account":"b0y2k31","prev_block":"003ea73c674962ad0e406d6d49736092b43fb385","nonce":"219420911219087363"},"pow_summary":3858814423}},"props":{"account_creation_fee":{"amount":"1","precision":3,"nai":"@@000000021"},"maximum_block_size":131072,"hbd_interest_rate":1236}}' ),
    ( 39, 39, 'claim_reward_balance_operation', '{"account":"ocrdu","reward_hive":{"amount":"1005","precision":3,"nai":"@@000000021"},"reward_hbd":{"amount":"1006","precision":3,"nai":"@@000000013"},"reward_vests":{"amount":"185025103","precision":6,"nai":"@@000000037"}}' ),
    ( 51, 51, 'author_reward_operation', '{"author":"anon","permlink":"that-cool-two-handed-puppet-is-back-with-a-dancing-video","hbd_payout":{"amount":"1007","precision":3,"nai":"@@000000013"},"hive_payout":{"amount":"1008","precision":3,"nai":"@@000000021"},"vesting_payout":{"amount":"235563374","precision":6,"nai":"@@000000037"},"curators_vesting_payout":{"amount":"455422524","precision":6,"nai":"@@000000037"},"payout_must_be_claimed":false}' ),
    ( 55, 55, 'interest_operation', '{"owner":"ikigai","interest":{"amount":"3","precision":3,"nai":"@@000000013"},"is_saved_into_hbd_balance":true}' ),
    ( 63, 63, 'comment_benefactor_reward_operation', '{"benefactor":"good-karma","author":"abit","permlink":"hard-fork-18-how-to-use-author-reward-splitting-feature","hbd_payout":{"amount":"1009","precision":3,"nai":"@@000000013"},"hive_payout":{"amount":"1010","precision":3,"nai":"@@000000021"},"vesting_payout":{"amount":"4754505657","precision":6,"nai":"@@000000037"},"payout_must_be_claimed":false}' ),
    ( 68, 68, 'hardfork_hive_operation', '{"account":"abduhawab","treasury":"steem.dao","other_affected_accounts":[],"hbd_transferred":{"amount":"1011","precision":3,"nai":"@@000000013"},"hive_transferred":{"amount":"1012","precision":3,"nai":"@@000000021"},"vests_converted":{"amount":"3399458160520","precision":6,"nai":"@@000000037"},"total_hive_from_vests":{"amount":"1013","precision":3,"nai":"@@000000021"}}' ),
    ( 69, 69, 'hardfork_hive_restore_operation', '{"account":"aellly","treasury":"steem.dao","hbd_transferred":{"amount":"1014","precision":3,"nai":"@@000000013"},"hive_transferred":{"amount":"1015","precision":3,"nai":"@@000000021"}}' ),
    ( 74, 74, 'dhf_conversion_operation', '{"treasury":"hive.fund","hive_amount_in":{"amount":"1016","precision":3,"nai":"@@000000021"},"hbd_amount_out":{"amount":"1017","precision":3,"nai":"@@000000013"}}' ),
    ( 77, 77, 'transfer_to_vesting_completed_operation', '{"from_account":"steemit70","to_account":"steemit","hive_vested":{"amount":"1018","precision":3,"nai":"@@000000021"},"vesting_shares_received":{"amount":"100000000","precision":6,"nai":"@@000000037"}}' ),
    ( 88, 88, 'collateralized_convert_immediate_conversion_operation', '{"owner":"alice","requestid":7,"hbd_out":{"amount":"1019","precision":3,"nai":"@@000000013"}}' ),
    ( 90, 90, 'escrow_rejected_operation', '{"from":"alice","to":"bob","agent":"carol","escrow_id":8,"hbd_amount":{"amount":"1020","precision":3,"nai":"@@000000013"},"hive_amount":{"amount":"1021","precision":3,"nai":"@@000000021"},"fee":{"amount":"1","precision":3,"nai":"@@000000021"}}' );

  INSERT INTO public.named_fields VALUES
    ( 'witness_update_operation', '{props}', 'hbd_interest_rate', 'pxs_interest_rate' ),
    ( 'pow_operation', '{props}', 'hbd_interest_rate', 'pxs_interest_rate' ),
    ( 'comment_options_operation', '{}', 'percent_hbd', 'percent_pxs' ),
    ( 'escrow_transfer_operation', '{}', 'hbd_amount', 'pxs_amount' ),
    ( 'escrow_transfer_operation', '{}', 'hive_amount', 'pixa_amount' ),
    ( 'escrow_release_operation', '{}', 'hbd_amount', 'pxs_amount' ),
    ( 'escrow_release_operation', '{}', 'hive_amount', 'pixa_amount' ),
    ( 'pow2_operation', '{props}', 'hbd_interest_rate', 'pxs_interest_rate' ),
    ( 'claim_reward_balance_operation', '{}', 'reward_hive', 'reward_pixa' ),
    ( 'claim_reward_balance_operation', '{}', 'reward_hbd', 'reward_pxs' ),
    ( 'author_reward_operation', '{}', 'hbd_payout', 'pxs_payout' ),
    ( 'author_reward_operation', '{}', 'hive_payout', 'pixa_payout' ),
    ( 'interest_operation', '{}', 'is_saved_into_hbd_balance', 'is_saved_into_pxs_balance' ),
    ( 'comment_benefactor_reward_operation', '{}', 'hbd_payout', 'pxs_payout' ),
    ( 'comment_benefactor_reward_operation', '{}', 'hive_payout', 'pixa_payout' ),
    ( 'hardfork_hive_operation', '{}', 'hbd_transferred', 'pxs_transferred' ),
    ( 'hardfork_hive_operation', '{}', 'hive_transferred', 'pixa_transferred' ),
    ( 'hardfork_hive_operation', '{}', 'total_hive_from_vests', 'total_pixa_from_vests' ),
    ( 'hardfork_hive_restore_operation', '{}', 'hbd_transferred', 'pxs_transferred' ),
    ( 'hardfork_hive_restore_operation', '{}', 'hive_transferred', 'pixa_transferred' ),
    ( 'dhf_conversion_operation', '{}', 'hive_amount_in', 'pixa_amount_in' ),
    ( 'dhf_conversion_operation', '{}', 'hbd_amount_out', 'pxs_amount_out' ),
    ( 'transfer_to_vesting_completed_operation', '{}', 'hive_vested', 'pixa_vested' ),
    ( 'collateralized_convert_immediate_conversion_operation', '{}', 'hbd_out', 'pxs_out' ),
    ( 'escrow_rejected_operation', '{}', 'hbd_amount', 'pxs_amount' ),
    ( 'escrow_rejected_operation', '{}', 'hive_amount', 'pixa_amount' );

  -- for hive.process_operation_noexcept: an escrow transfer, and a vote that no function is made for
  CREATE TABLE public.other_ops( id INT, op_type_id SMALLINT, body_value JSONB );
  INSERT INTO public.other_ops
  SELECT 1027, o.op_type_id, o.body_value FROM public.named_ops o WHERE o.id = 27;
  INSERT INTO public.other_ops VALUES ( 1000, 0, '{"voter":"alice","author":"bob","permlink":"art","weight":10000}' );

  -- the same operations as the node writes them, 100 further
  INSERT INTO public.named_ops
  SELECT o.id + 100, o.op_type_id, o.type_name, jsonb_build_object( 'type', o.type_name, 'value', o.body_value )::hafd.operation::jsonb->'value'
  FROM public.named_ops o;
END;
$BODY$
;

CREATE OR REPLACE PROCEDURE haf_admin_test_when()
LANGUAGE 'plpgsql'
AS
$BODY$
DECLARE
  __type TEXT;
BEGIN
  -- one function for each type of operation; made here because an update of the extension drops what refers to its types
  FOR __type IN SELECT DISTINCT o.type_name FROM public.named_ops o LOOP
    EXECUTE format( 'CREATE FUNCTION public.on_named( op public.named_ops, o hive.%I ) RETURNS VOID LANGUAGE sql AS
      $f$ INSERT INTO public.named_seen VALUES ( op.id, to_jsonb( o ) ) $f$', __type );
  END LOOP;

  PERFORM hive.process_operation( o, 'public', 'on_named' ) FROM public.named_ops o ORDER BY o.id;

  -- hive.process_operation_noexcept does the same, and passes over an operation nobody made a function for
  CREATE FUNCTION public.on_other( op public.other_ops, o hive.escrow_transfer_operation ) RETURNS VOID LANGUAGE sql AS
    $f$ INSERT INTO public.named_seen VALUES ( op.id, to_jsonb( o ) ) $f$;
  PERFORM hive.process_operation_noexcept( o, 'public', 'on_other' ) FROM public.other_ops o ORDER BY o.id;
END;
$BODY$
;

CREATE OR REPLACE FUNCTION public.same_value( _typed JSONB, _written JSONB )
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
AS
$$
  -- an amount is {"amount": "1001", ...} in the JSON of an operation and {"amount": 1001, ...} as a column
  SELECT CASE WHEN jsonb_typeof( _written ) = 'object'
              THEN _typed->>'amount' = _written->>'amount' AND _typed->>'precision' = _written->>'precision' AND _typed->>'nai' = _written->>'nai'
              ELSE _typed = _written END;
$$;

CREATE OR REPLACE PROCEDURE haf_admin_test_then()
LANGUAGE 'plpgsql'
AS
$BODY$
DECLARE
  __op RECORD;
  __field RECORD;
  __hive JSONB;
  __pixa JSONB;
  __written JSONB;
  __typed JSONB;
  __seen JSONB;
  __both JSONB;
  __refused BOOLEAN;
BEGIN
  ASSERT ( SELECT count(*) FROM public.named_ops ) = 32, 'operations of the test are missing';
  ASSERT ( SELECT count(*) FROM public.named_seen s WHERE s.id < 1000 ) = 32, 'hive.process_operation did not give every operation';
  ASSERT ( SELECT s.o = ( SELECT t.o FROM public.named_seen t WHERE t.id = 27 ) FROM public.named_seen s WHERE s.id = 1027 ),
    'hive.process_operation_noexcept did not give the escrow transfer';
  ASSERT NOT EXISTS ( SELECT 1 FROM public.named_seen s WHERE s.id = 1000 ), 'a vote reached a function made for another operation';

  FOR __op IN SELECT o.* FROM public.named_ops o WHERE o.id < 100 ORDER BY o.id LOOP
    __hive := jsonb_build_object( 'type', __op.type_name, 'value', __op.body_value );
    __written := __hive::hafd.operation::jsonb;
    SELECT jsonb_build_object( 'type', o.type_name, 'value', o.body_value ) INTO __pixa FROM public.named_ops o WHERE o.id = __op.id + 100;

    -- either spelling is the same operation, and what is written is the node's spelling
    ASSERT ( SELECT __hive::hafd.operation = __pixa::hafd.operation ), format( '%s: Hive''s names and Pixa''s names gave different operations', __op.type_name );
    ASSERT __written = __pixa, format( '%s: written as %s', __op.type_name, __written );
    ASSERT ( SELECT __pixa::hafd.operation::jsonb = __pixa ), format( '%s: JSON changed on the way', __op.type_name );

    EXECUTE format( 'SELECT to_jsonb( $1::hafd.operation::hive.%I )', __op.type_name ) INTO __typed USING __hive;

    FOR __field IN SELECT f.* FROM public.named_fields f WHERE f.type_name = __op.type_name LOOP
      -- written under Pixa's name only, with the value given under Hive's name
      ASSERT __written #> ( ARRAY['value'] || __field.holder || __field.pixa_name ) = __op.body_value #> ( __field.holder || __field.hive_name ),
        format( '%s: %s was not written as %s: %s', __op.type_name, __field.hive_name, __field.pixa_name, __written );
      ASSERT NOT ( __written #> ( ARRAY['value'] || __field.holder ) ? __field.hive_name ),
        format( '%s: %s is still written', __op.type_name, __field.hive_name );
      -- the typed operation keeps its column, and the column holds the value
      ASSERT public.same_value( __typed #> ( __field.holder || __field.hive_name ), __op.body_value #> ( __field.holder || __field.hive_name ) ),
        format( '%s: column %s holds %s', __op.type_name, __field.hive_name, __typed #> ( __field.holder || __field.hive_name ) );
    END LOOP;

    -- hive.process_operation gives the typed operation, whichever way its JSON is spelled
    SELECT s.o INTO __seen FROM public.named_seen s WHERE s.id = __op.id;
    ASSERT __seen = __typed, format( '%s: hive.process_operation gave %s for Hive''s names', __op.type_name, __seen );
    SELECT s.o INTO __seen FROM public.named_seen s WHERE s.id = __op.id + 100;
    ASSERT __seen = __typed, format( '%s: hive.process_operation gave %s for Pixa''s names', __op.type_name, __seen );
  END LOOP;

  ASSERT ( SELECT count(*) FROM public.named_fields ) = 26, 'renamed fields of the test are missing';

  -- both names together: accepted when they say the same, as in the node
  SELECT jsonb_build_object( 'type', o.type_name, 'value', o.body_value ) INTO __hive FROM public.named_ops o WHERE o.id = 27;
  SELECT jsonb_build_object( 'type', o.type_name, 'value', o.body_value ) INTO __pixa FROM public.named_ops o WHERE o.id = 127;
  __both := jsonb_set( __pixa, '{value,hbd_amount}', __hive #> '{value,hbd_amount}' );
  ASSERT ( SELECT __both::hafd.operation = __pixa::hafd.operation ), 'both names with the same value were not read as one field';

  -- and refused when they differ: only one of them could be what was signed
  __both := jsonb_set( __pixa, '{value,hbd_amount}', '{"amount":"1","precision":3,"nai":"@@000000013"}' );
  __refused := FALSE;
  BEGIN
    PERFORM __both::hafd.operation;
  EXCEPTION WHEN OTHERS THEN
    __refused := SQLERRM LIKE '%hbd_amount and pxs_amount are the same field and hold different values%';
    ASSERT __refused, format( 'refused for another reason: %s', SQLERRM );
  END;
  ASSERT __refused, 'two different amounts for one field were accepted';

  -- a key that is no field at all is left aside, as before
  ASSERT ( SELECT jsonb_set( __pixa, '{value,no_such_field}', '1' )::hafd.operation = __pixa::hafd.operation ), 'an unknown key changed the operation';

  -- the keys of witness_set_properties are data inside the signed operation: they stay as they were signed
  __hive := '{"type":"witness_set_properties_operation","value":{"owner":"alice","props":[["hbd_interest_rate","e803"],["key","0295a26f54381a6dba8eb5dc7536e57db267685f9386c714ead9be39a905364a88"]],"extensions":[]}}';
  ASSERT ( SELECT __hive::hafd.operation::jsonb = __hive ), format( 'witness properties changed on the way: %s', __hive::hafd.operation::jsonb );
  ASSERT ( SELECT p.prop_value::TEXT = '1000' FROM hive.extract_set_witness_properties( __hive #>> '{value,props}' ) p WHERE p.prop_name = 'hbd_interest_rate' ),
    'hbd_interest_rate of witness_set_properties was not read';
END;
$BODY$
;
