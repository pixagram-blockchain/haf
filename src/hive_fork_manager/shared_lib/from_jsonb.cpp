#include <cstdint>
#include "from_jsonb.hpp"

#include <psql_utils/postgres_includes.hpp>
#include <psql_utils/pg_cxx.hpp>

#include <fc/variant.hpp>
#include <fc/variant_object.hpp>

#include <hive/protocol/legacy_field_names.hpp>

#include <map>
#include <string>

namespace {

template <typename Storage>
void set_member(hive::protocol::fixed_string_impl<Storage>& member, const JsonbValue& json);
void set_member(hive::protocol::json_string& member, const JsonbValue& json);
void set_member(std::string& member, const JsonbValue& json);
void set_member(hive::protocol::public_key_type& member, const JsonbValue& json);
[[maybe_unused]]
void set_member(int8_t& member, const JsonbValue& json);
void set_member(uint8_t& member, const JsonbValue& json);
void set_member(int16_t& member, const JsonbValue& json);
void set_member(uint16_t& member, const JsonbValue& json);
[[maybe_unused]]
void set_member(int32_t& member, const JsonbValue& json);
void set_member(uint32_t& member, const JsonbValue& json);
void set_member(int64_t& member, const JsonbValue& json);
void set_member(uint64_t& member, const JsonbValue& json);
template <typename T>
void set_member(fc::safe<T>& member, const JsonbValue& json);
void set_member(hive::protocol::legacy_asset& member, const JsonbValue& json);
void set_member(hive::protocol::legacy_hive_asset& member, const JsonbValue& json);
void set_member(hive::protocol::asset& member, const JsonbValue& json);
void set_member(fc::time_point_sec& member, const JsonbValue& json);
void set_member(fc::sha256& member, const JsonbValue& json);
void set_member(fc::ripemd160& member, const JsonbValue& json);
template<typename T, size_t N>
void set_member(fc::array<T, N>& member, const JsonbValue& json);
void set_member(bool& member, const JsonbValue& json);
template <typename A, typename B>
void set_member(std::pair<A, B>& member, const JsonbValue& json);
template <typename T>
void set_member(fc::optional<T>& member, const JsonbValue& json);
void set_member(std::vector<char>& member, const JsonbValue& json);
template <typename T>
void set_member(std::vector<T>& member, const JsonbValue& json);
template <typename T>
void set_member(boost::container::flat_set<T>& member, const JsonbValue& json);
template <typename T>
void set_member(flat_set_ex<T>& member, const JsonbValue& json);
template <typename K, typename T>
void set_member(boost::container::flat_map<K, T>& member, const JsonbValue& json);
template <typename T>
void set_member(T& member, const JsonbValue& json);
template <typename... Types>
void set_member(fc::static_variant<Types...>& member, const JsonbValue& json);

uint64_t string_to_uint64(const fc::string& str)
{
  // Use fc to convert string to integer. This should guarantee that direct conversion from jsonb yields the same results as indirect one
  uint64_t i = 0;
  fc::variant v(str);
  fc::from_variant(v, i);
  return i;
}

uint64_t numeric_to_uint64(Datum num)
{
  const char* str = DatumGetCString(PsqlTools::PsqlUtils::cxx_direct_call_pg(numeric_out, num));
  return string_to_uint64(str);
}

template <typename T>
void fill_members(T& obj, const JsonbValue& json);

template <typename Storage>
void set_member(hive::protocol::fixed_string_impl<Storage>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  member = std::string(json.val.string.val, json.val.string.len);
}
void set_member(hive::protocol::json_string& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  member = std::string(json.val.string.val, json.val.string.len);
}
void set_member(std::string& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  member = std::string(json.val.string.val, json.val.string.len);
}
void set_member(hive::protocol::public_key_type& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  const auto str = std::string(json.val.string.val, json.val.string.len);
  member = hive::protocol::public_key_type(str);
}
void set_member(int8_t& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvNumeric);
  // TODO: error on overflow?
  member = static_cast<int8_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
}
void set_member(uint8_t& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvNumeric);
  member = static_cast<uint8_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
}
void set_member(int16_t& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvNumeric);
  member = static_cast<int16_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
}
void set_member(uint16_t& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvNumeric);
  // TODO: error on overflow?
  member = static_cast<uint16_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
}
void set_member(int32_t& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvNumeric);
  member = static_cast<int32_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
}
void set_member(uint32_t& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvNumeric);
  // TODO: error on overflow?
  member = static_cast<uint32_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
}
void set_member(int64_t& member, const JsonbValue& json)
{
  if (json.type == jbvNumeric)
  {
    // TODO: error on overflow?
    member = static_cast<int64_t>(numeric_to_uint64(NumericGetDatum(json.val.numeric)));
  }
  else if (json.type == jbvString)
  {
    // TODO: error on overflow?
    const auto str = fc::string(json.val.string.val, json.val.string.len);
    member = static_cast<int64_t>(string_to_uint64(str));
  }
  else
  {
    FC_THROW_EXCEPTION(fc::invalid_arg_exception, "Must be numeric or string type");
  }
}
void set_member(uint64_t& member, const JsonbValue& json)
{
  if (json.type == jbvNumeric)
  {
    member = numeric_to_uint64(NumericGetDatum(json.val.numeric));
  }
  else if (json.type == jbvString)
  {
    const auto str = fc::string(json.val.string.val, json.val.string.len);
    member = string_to_uint64(str);
  }
  else
  {
    FC_THROW_EXCEPTION(fc::invalid_arg_exception, "Must be numeric or string type");
  }
}
template <typename T>
void set_member(fc::safe<T>& member, const JsonbValue& json)
{
  T tmp;
  set_member(tmp, json);
  member.value = tmp;
}
void set_member(hive::protocol::legacy_asset& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  const auto str = std::string(json.val.string.val, json.val.string.len);
  member = hive::protocol::legacy_asset::from_string(str);
}
void set_member(hive::protocol::legacy_hive_asset& member, const JsonbValue& json)
{
  hive::protocol::asset a;
  set_member(a, json);
  member = hive::protocol::legacy_hive_asset::from_asset(a);
}
void set_member(hive::protocol::asset& member, const JsonbValue& json)
{
  if(hive::protocol::serialization_mode_controller::legacy_enabled())
  {
    hive::protocol::legacy_asset a;
    set_member(a, json);
    member = a.to_asset();
  }
  else
  {
    FC_ASSERT(json.type == jbvBinary);
    FC_ASSERT(JsonContainerIsObject(json.val.binary.data));
    JsonbValue amount {};
    JsonbValue precision {};
    JsonbValue nai {};
    PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, json.val.binary.data, "amount", 6, &amount);
    PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, json.val.binary.data, "precision", 9, &precision);
    PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, json.val.binary.data, "nai", 3, &nai);
    FC_ASSERT(amount.type == jbvString);
    FC_ASSERT(precision.type == jbvNumeric);
    FC_ASSERT(nai.type == jbvString);
    const auto amountStr = std::string(amount.val.string.val, amount.val.string.len);
    const auto naiStr = std::string(nai.val.string.val, nai.val.string.len);
    uint8_t precisionInt;
    set_member(precisionInt, precision);
    const auto amountInt = boost::lexical_cast<int64_t>(amountStr);
    FC_ASSERT(amountInt >= 0, "Asset amount cannot be negative");
    member.amount = amountInt;
    member.symbol = hive::protocol::asset_symbol_type::from_nai_string(naiStr.c_str(), precisionInt);
  }
}
void set_member(fc::time_point_sec& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  const auto str = std::string(json.val.string.val, json.val.string.len);
  member = fc::time_point_sec::from_iso_string(str);
}
void set_member(fc::sha256& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  if (json.val.string.len > 0)
  {
    std::vector<char> data;
    set_member(data, json);
    memcpy(&member, data.data(), fc::min<size_t>(data.size(), sizeof(member)));
  }
  else
  {
    member = {};
  }
}
void set_member(fc::ripemd160& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  if (json.val.string.len > 0)
  {
    std::vector<char> data;
    set_member(data, json);
    memcpy(&member, data.data(), fc::min<size_t>(data.size(), sizeof(member)));
  }
  else
  {
    member = {};
  }
}
template<typename T, size_t N>
void set_member(fc::array<T, N>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  if (json.val.string.len > 0)
  {
    std::vector<char> data;
    set_member(data, json);
    memcpy(&member, data.data(), fc::min<size_t>(data.size(), sizeof(member)));
  }
  else
  {
    member = {};
  }
}
void set_member(bool& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvBool);
  member = json.val.boolean;
}
template <typename A, typename B>
void set_member(std::pair<A, B>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsArray(json.val.binary.data));
  const auto elementCount = JsonContainerSize(json.val.binary.data);
  FC_ASSERT(elementCount == 2);
  A a{};
  B b{};
  set_member(a, *PsqlTools::PsqlUtils::cxx_call_pg(getIthJsonbValueFromContainer, json.val.binary.data, 0));
  set_member(b, *PsqlTools::PsqlUtils::cxx_call_pg(getIthJsonbValueFromContainer, json.val.binary.data, 1));
  member = std::pair(a, b);
}
template <typename T>
void set_member(fc::optional<T>& member, const JsonbValue& json)
{
  if (json.type == jbvNull)
  {
    member = {};
  }
  else
  {
    T tmp{};
    set_member(tmp, json);
    member = tmp;
  }
}
void set_member(std::vector<char>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvString);
  const auto buflen = json.val.string.len / 2;
  member.resize(buflen, 0);
  const fc::string str = std::string(json.val.string.val, json.val.string.len);
  fc::from_hex(str, member.data(), buflen);
}
template <typename T>
void set_member(std::vector<T>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsArray(json.val.binary.data));
  const auto elementCount = JsonContainerSize(json.val.binary.data);
  member.resize(elementCount);
  for (uint32 n = 0; n < elementCount; ++n)
  {
    set_member(member[n], *PsqlTools::PsqlUtils::cxx_call_pg(getIthJsonbValueFromContainer, json.val.binary.data, n));
  }
}
template <typename T>
void set_member(boost::container::flat_set<T>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsArray(json.val.binary.data));
  const auto elementCount = JsonContainerSize(json.val.binary.data);
  member.reserve(elementCount);
  for (uint32 n = 0; n < elementCount; ++n)
  {
    T t {};
    set_member(t, *PsqlTools::PsqlUtils::cxx_call_pg(getIthJsonbValueFromContainer, json.val.binary.data, n));
    member.insert(std::move(t));
  }
}
template <typename T>
void set_member(flat_set_ex<T>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsArray(json.val.binary.data));
  const auto elementCount = JsonContainerSize(json.val.binary.data);
  member.reserve(elementCount);
  for (uint32 n = 0; n < elementCount; ++n)
  {
    T tmp {};
    set_member(tmp, *PsqlTools::PsqlUtils::cxx_call_pg(getIthJsonbValueFromContainer, json.val.binary.data, n));
    if (!member.empty())
    {
      FC_ASSERT(tmp > *member.rbegin(), "Items should be unique and sorted");
    }
    member.insert(std::move(tmp));
  }
}
template<typename K, typename T>
void set_member(boost::container::flat_map<K, T>& member, const JsonbValue& json)
{
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsArray(json.val.binary.data));
  const auto elementCount = JsonContainerSize(json.val.binary.data);
  member.reserve(elementCount);
  for (uint32 n = 0; n < elementCount; ++n)
  {
    std::pair<K, T> tmp {};
    set_member(tmp, *PsqlTools::PsqlUtils::cxx_call_pg(getIthJsonbValueFromContainer, json.val.binary.data, n));
    member.insert(std::move(tmp));
  }
}
template <typename T>
void set_member(T& member, const JsonbValue& json)
{
  static_assert(fc::reflector<T>::is_defined::value);
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsObject(json.val.binary.data));
  fill_members(member, json);
}

template<typename T>
class member_from_jsonb_visitor
{
  public:
    member_from_jsonb_visitor(T* op, const JsonbValue& jsonb) :
      op(op), jsonb(jsonb)
    {
      FC_ASSERT(jsonb.type == jbvBinary);
      FC_ASSERT(JsonContainerIsObject(jsonb.val.binary.data));
    }

    template<typename Member, class Class>
    void operator()(Member Class::*member, const char* name) const
    {
      JsonbValue value {};
      if (PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, jsonb.val.binary.data, name, strlen(name), &value))
      {
        set_member(op->*member, value);
        ++members_found;
      }
    }

    // how many keys of the object were members of the structure
    uint32_t found() const { return members_found; }

  private:
    T* op;
    const JsonbValue& jsonb;
    mutable uint32_t members_found = 0;
};

// Pixa: the node names the PXS and PIXA fields after Pixa (pxs_amount, reward_pixa, ...) and still reads
// the names Hive gave them (hbd_amount, reward_hive, ...). So does this reader: without it a field given
// under Hive's name would be left out without a word, and an amount would be read as zero.
struct legacy_member
{
  std::string hive_name;
  JsonbValue value {};
};
// Pixa's name of a member -> what the object holds under Hive's name for it
using legacy_members = std::map<std::string, legacy_member>;

// The node's own table decides what is a renamed field: one key is given to it at a time.
std::string pixa_field_name(const std::string& name)
{
  fc::variant renamed;
  if (!hive::protocol::rename_legacy_field_names(fc::variant(fc::mutable_variant_object(name, fc::variant())), renamed))
    return std::string();
  return renamed.get_object().begin()->key();
}

legacy_members find_legacy_members(const JsonbValue& json)
{
  legacy_members result;
  JsonbIterator* iterator = PsqlTools::PsqlUtils::cxx_call_pg(JsonbIteratorInit, json.val.binary.data);
  JsonbValue key {};
  for (;;)
  {
    // nested objects are skipped: they are read, and looked at, on their own turn
    const JsonbIteratorToken token = PsqlTools::PsqlUtils::cxx_call_pg(JsonbIteratorNext, &iterator, &key, true);
    if (token == WJB_DONE)
      break;
    if (token != WJB_KEY)
      continue;
    legacy_member member;
    member.hive_name = std::string(key.val.string.val, key.val.string.len);
    const std::string pixa_name = pixa_field_name(member.hive_name);
    if (pixa_name.empty())
      continue;
    PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, json.val.binary.data, member.hive_name.c_str(), member.hive_name.size(), &member.value);
    result.emplace(pixa_name, std::move(member));
  }
  return result;
}

std::string json_text(const JsonbValue& value)
{
  JsonbValue copy = value;
  Jsonb* jsonb = PsqlTools::PsqlUtils::cxx_call_pg(JsonbValueToJsonb, &copy);
  char* text = PsqlTools::PsqlUtils::cxx_call_pg(JsonbToCString, static_cast<StringInfo>(nullptr), &jsonb->root, static_cast<int>(VARSIZE(jsonb)));
  const std::string result(text);
  pfree(text);
  pfree(jsonb);
  return result;
}

template<typename T>
class legacy_member_from_jsonb_visitor
{
  public:
    legacy_member_from_jsonb_visitor(T* op, const JsonbValue& jsonb, const legacy_members& legacy) :
      op(op), jsonb(jsonb), legacy(legacy)
    {}

    template<typename Member, class Class>
    void operator()(Member Class::*member, const char* name) const
    {
      const auto itr = legacy.find(name);
      if (itr == legacy.end())
        return;
      JsonbValue value {};
      if (PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, jsonb.val.binary.data, name, strlen(name), &value))
      {
        // both names given: as in the node, only one of them could match what was signed
        FC_ASSERT(json_text(value) == json_text(itr->second.value),
          "${old_name} and ${new_name} are the same field and hold different values",
          ("old_name", itr->second.hive_name)("new_name", std::string(name)));
        return;
      }
      set_member(op->*member, itr->second.value);
    }

  private:
    T* op;
    const JsonbValue& jsonb;
    const legacy_members& legacy;
};

class static_variant_from_jsonb_visitor
{
  public:
    using result_type = void;

    static_variant_from_jsonb_visitor(const JsonbValue& jsonb) : jsonb(jsonb)
    {}

    template<typename T>
    void operator()(T& op) const
    {
      set_member(op, jsonb);
    }

  private:
    const JsonbValue& jsonb;
};

   struct get_static_variant_name
   {
     std::string& name;
      get_static_variant_name( std::string& n )
         : name( n ) {}

      typedef void result_type;

      template< typename T > void operator()( const T& v )const
      {
         name = fc::trim_typename_namespace( fc::get_typename< T >::name() );
      }
   };

template <typename... Types>
void set_member(fc::static_variant<Types...>& member, const JsonbValue& json)
{
  // TODO: copied from fc::from_variant( const fc::variant& v, fc::static_variant<T...>& s )
  static std::map< std::string, int64_t > to_tag = []()
  {
    std::map< std::string, int64_t > name_map;
    for( int i = 0; i < fc::static_variant<Types...>::count(); ++i )
    {
      std::string n;
      get_static_variant_name visitor(n);
      fc::static_variant<Types...> tmp(i, visitor);
      name_map[n] = i;
    }
    return name_map;
  }();
  FC_ASSERT(json.type == jbvBinary);
  FC_ASSERT(JsonContainerIsObject(json.val.binary.data));
  JsonbValue type {};
  JsonbValue value {};
  PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, json.val.binary.data, "type", 4, &type);
  PsqlTools::PsqlUtils::cxx_call_pg(getKeyJsonValueFromContainer, json.val.binary.data, "value", 5, &value);
  FC_ASSERT(type.type == jbvString);
  FC_ASSERT(value.type == jbvBinary);
  FC_ASSERT(JsonContainerIsObject(value.val.binary.data));
  const auto tag = std::string(type.val.string.val, type.val.string.len);
  const auto itr = to_tag.find(tag);
  FC_ASSERT( itr != to_tag.end(), "Invalid object name: ${n}", ("n", tag) );
  const int64_t which = itr->second;
  static_variant_from_jsonb_visitor visitor(value);
  member = fc::static_variant<Types...>(which, visitor);
}

template <typename T>
void fill_members(T& obj, const JsonbValue& json)
{
  const member_from_jsonb_visitor visitor(&obj, json);
  fc::reflector<T>::visit(visitor);
  // Pixa: a key that no member took may be Hive's name of a member
  if (visitor.found() < JsonContainerSize(json.val.binary.data))
  {
    const legacy_members legacy = find_legacy_members(json);
    if (!legacy.empty())
      fc::reflector<T>::visit(legacy_member_from_jsonb_visitor(&obj, json, legacy));
  }
}

}

hive::protocol::operation operation_from_jsonb_value(const JsonbValue& json)
{
  hive::protocol::operation op;
  set_member(op, json);
  return op;
}
